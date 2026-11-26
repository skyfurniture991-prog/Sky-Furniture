/* eslint-disable react-refresh/only-export-components */
import { createContext, useCallback, useContext, useEffect, useMemo, useState } from "react";
import { useNavigate } from "react-router-dom";
import { isSupabaseConfigured, supabase } from "../lib/supabase";
import { useToast } from "./ToastContext";

const AuthContext = createContext(null);
const RETURN_PATH_KEY = "sky.auth.returnPath";

const isStoreAdminUser = (u) => {
  if (!u) return false;
  return u.email === "admin@skyfurniture.id" || u.user_metadata?.role === "admin";
};

const safeInternalPath = (raw) => {
  if (typeof raw !== "string") return "/";
  const trimmed = raw.trim();
  if (!trimmed.startsWith("/") || trimmed.startsWith("//")) return "/";
  return trimmed;
};

export function AuthProvider({ children }) {
  const toast = useToast();
  const navigate = useNavigate();
  const [user, setUser] = useState(null);
  const [session, setSession] = useState(null);
  const [loading, setLoading] = useState(() => Boolean(isSupabaseConfigured && supabase));

  const consumeReturnPath = useCallback(() => {
    try {
      const saved = sessionStorage.getItem(RETURN_PATH_KEY);
      if (!saved) return;
      sessionStorage.removeItem(RETURN_PATH_KEY);
      const target = safeInternalPath(saved);
      const current = `${window.location.pathname}${window.location.search}`;
      if (target !== current || window.location.hash.includes("access_token")) {
        navigate(target, { replace: true });
      }
    } catch {
      /* ignore */
    }
  }, [navigate]);

  // Inisialisasi sesi saat aplikasi dimuat & pasang event listener
  useEffect(() => {
    if (!isSupabaseConfigured || !supabase) return;

    let isMounted = true;

    async function initSession() {
      try {
        const { data: { session: initialSession }, error } = await supabase.auth.getSession();
        if (error) throw error;
        if (isMounted) {
          const sUser = initialSession?.user ?? null;
          // Akun admin toko tidak boleh dianggap sebagai login pelanggan/pembeli
          if (isStoreAdminUser(sUser)) {
            setSession(null);
            setUser(null);
          } else {
            setSession(initialSession);
            setUser(sUser);
            if (sUser) consumeReturnPath();
          }
        }
      } catch (err) {
        console.warn("Gagal mengambil sesi auth:", err);
      } finally {
        if (isMounted) setLoading(false);
      }
    }

    initSession();

    const { data: { subscription } } = supabase.auth.onAuthStateChange((event, newSession) => {
      if (!isMounted) return;
      const sUser = newSession?.user ?? null;
      if (isStoreAdminUser(sUser)) {
        setSession(null);
        setUser(null);
      } else {
        setSession(newSession);
        setUser(sUser);
        if (event === "SIGNED_IN" && sUser) {
          consumeReturnPath();
        }
      }
      setLoading(false);
    });

    return () => {
      isMounted = false;
      subscription?.unsubscribe();
    };
  }, [consumeReturnPath]);

  /**
   * Masuk dengan akun Google via Supabase OAuth.
   *
   * @param {string} [returnPath] Halaman tujuan setelah berhasil login
   */
  const signInWithGoogle = useCallback(async (returnPath) => {
    if (!isSupabaseConfigured || !supabase) {
      toast.error("Layanan Autentikasi Belum Siap", "Supabase belum terkonfigurasi dengan benar.");
      return;
    }

    try {
      const fallbackPath = `${window.location.pathname}${window.location.search}`;
      const targetPath = safeInternalPath(typeof returnPath === "string" ? returnPath : fallbackPath);
      sessionStorage.setItem(RETURN_PATH_KEY, targetPath);

      // Arahkan kembali ke root origin agar cocok dengan Site URL di Supabase, lalu AuthProvider
      // mengembalikan pengguna ke targetPath (/checkout, /pesanan, dll.) setelah token diterima.
      const redirectUrl = window.location.origin;

      const { error } = await supabase.auth.signInWithOAuth({
        provider: "google",
        options: {
          redirectTo: redirectUrl,
          queryParams: {
            access_type: "offline",
            prompt: "consent",
          },
        },
      });

      if (error) throw error;
    } catch (err) {
      console.error("Gagal memulai Google Sign-In:", err);
      toast.error("Gagal Masuk dengan Google", err.message || "Silakan coba lagi.");
    }
  }, [toast]);

  /**
   * Keluar dari akun
   */
  const signOut = useCallback(async () => {
    try {
      sessionStorage.removeItem(RETURN_PATH_KEY);
    } catch {
      /* ignore */
    }
    if (!isSupabaseConfigured || !supabase) {
      setUser(null);
      setSession(null);
      return;
    }

    try {
      const { error } = await supabase.auth.signOut();
      if (error) throw error;
      setUser(null);
      setSession(null);
      toast.success("Berhasil Keluar", "Anda telah keluar dari akun.");
    } catch (err) {
      console.error("Gagal keluar:", err);
      toast.error("Gagal Keluar", err.message || "Terjadi kesalahan.");
    }
  }, [toast]);

  const value = useMemo(
    () => ({
      user,
      session,
      loading,
      isAuthenticated: Boolean(user),
      userName: user?.user_metadata?.full_name || user?.user_metadata?.name || user?.email?.split("@")[0] || "Pelanggan",
      userEmail: user?.email || "",
      userAvatar: user?.user_metadata?.avatar_url || user?.user_metadata?.picture || null,
      signInWithGoogle,
      signOut,
    }),
    [user, session, loading, signInWithGoogle, signOut]
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error("useAuth harus digunakan di dalam AuthProvider");
  return ctx;
}

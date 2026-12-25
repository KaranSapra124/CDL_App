"use client";

import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";

import { apiGet, apiPost, type AdminUser } from "@/lib/api";

export function AdminHeader() {
  const router = useRouter();
  const [user, setUser] = useState<AdminUser | null>(null);

  useEffect(() => {
    let cancelled = false;
    apiGet<AdminUser>("/admin/auth/me")
      .then((u) => {
        if (!cancelled) setUser(u);
      })
      .catch(() => {
        // Not signed in: send them to the login page.
        if (!cancelled) router.replace("/login");
      });
    return () => {
      cancelled = true;
    };
  }, [router]);

  async function signOut() {
    await apiPost("/admin/auth/logout", {}).catch(() => null);
    router.replace("/login");
    router.refresh();
  }

  return (
    <header className="sticky top-0 z-10 flex h-[72px] items-center justify-between border-b border-slate-200/80 bg-[#f7f8fa]/90 px-4 backdrop-blur sm:px-6 lg:px-8">
      <p className="text-sm font-medium text-slate-500">
        Workspace <span className="mx-2 text-slate-300">/</span>
        <span className="font-semibold text-slate-900">Admin console</span>
      </p>

      <div className="flex items-center gap-4">
        {user ? (
          <div className="text-right">
            <p className="text-sm font-semibold text-slate-900">{user.name || user.email}</p>
            <p className="text-xs capitalize text-slate-500">{user.role.replace("_", " ")}</p>
          </div>
        ) : (
          <div className="h-9 w-32 animate-pulse rounded bg-slate-100" aria-hidden="true" />
        )}
        <button
          type="button"
          onClick={signOut}
          className="rounded-lg border border-slate-200 bg-white px-3 py-2 text-sm font-medium text-slate-600 shadow-sm transition hover:border-slate-300 hover:text-slate-900"
        >
          Sign out
        </button>
      </div>
    </header>
  );
}

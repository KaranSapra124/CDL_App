import { Suspense, type ReactNode } from "react";

import { AdminHeader } from "@/components/admin/admin-header";
import { AdminSidebar } from "@/components/admin/admin-sidebar";

export default function AdminLayout({ children }: { children: ReactNode }) {
  return (
    <div className="flex min-h-screen bg-[#f7f8fa]">
      {/* The sidebar reads the current path, so it sits behind a Suspense boundary. */}
      <Suspense fallback={<aside className="hidden w-64 shrink-0 border-r border-slate-200 bg-white md:block" />}>
        <AdminSidebar />
      </Suspense>
      <div className="flex min-w-0 flex-1 flex-col">
        <AdminHeader />
        <main className="mx-auto w-full max-w-[1600px] flex-1 p-4 sm:p-6 lg:p-8">{children}</main>
      </div>
    </div>
  );
}

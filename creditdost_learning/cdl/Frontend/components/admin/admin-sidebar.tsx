"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";

type NavItem = { label: string; href: string };
type NavGroup = { title: string; items: NavItem[] };

// Only pages that exist are listed.
const NAV: NavGroup[] = [
  { title: "Overview", items: [{ label: "Dashboard", href: "/dashboard" }] },
  {
    title: "Learning management",
    items: [
      { label: "Courses", href: "/courses" },
      { label: "Case Studies", href: "/case-studies" },
    ],
  },
  {
    title: "Students",
    items: [
      { label: "All Students", href: "/students" },
      { label: "Manual Enrollment", href: "/students/enroll" },
      { label: "Certificates", href: "/certificates" },
    ],
  },
  {
    title: "Commerce",
    items: [{ label: "Transactions", href: "/payments" }],
  },
  {
    title: "Engagement",
    items: [
      { label: "Support Tickets", href: "/support" },
      { label: "Notifications", href: "/notifications" },
    ],
  },
];

export function AdminSidebar() {
  const pathname = usePathname();

  return (
    <aside className="sticky top-0 hidden h-screen w-[248px] shrink-0 flex-col overflow-y-auto border-r border-slate-200/80 bg-white px-3 py-5 md:flex">
      <div className="mb-9 flex items-center gap-3 px-3">
        <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-slate-900 text-white shadow-sm">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" className="h-5 w-5" aria-hidden="true">
            <path d="M22 10 12 5 2 10l10 5 10-5Z" strokeLinejoin="round" />
            <path d="M6 12v5c0 1.5 2.7 3 6 3s6-1.5 6-3v-5" strokeLinecap="round" strokeLinejoin="round" />
          </svg>
        </div>
        <div>
          <p className="text-[15px] font-bold leading-tight tracking-tight text-slate-900">Credit Dost</p>
          <p className="text-[10px] font-bold tracking-[0.16em] text-slate-400">ADMIN CONSOLE</p>
        </div>
      </div>

      <nav className="flex flex-col gap-7" aria-label="Admin navigation">
        {NAV.map((group) => (
          <div key={group.title}>
            <p className="mb-2 px-3 text-[10px] font-bold uppercase tracking-[0.14em] text-slate-400">
              {group.title}
            </p>
            <ul className="flex flex-col gap-0.5">
              {group.items.map((item) => {
                const active = pathname === item.href;
                return (
                  <li key={item.label}>
                    <Link
                      href={item.href}
                      aria-current={active ? "page" : undefined}
                      className={`block rounded-lg px-3 py-2 text-sm font-medium transition-colors ${
                        active ? "bg-slate-900 text-white shadow-sm" : "text-slate-600 hover:bg-slate-100 hover:text-slate-900"
                      }`}
                    >
                      {item.label}
                    </Link>
                  </li>
                );
              })}
            </ul>
          </div>
        ))}
      </nav>
    </aside>
  );
}

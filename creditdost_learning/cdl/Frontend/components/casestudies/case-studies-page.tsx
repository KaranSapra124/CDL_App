"use client";

import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";

import { ApiError } from "@/lib/api";
import {
  CASE_ISSUES,
  type CaseRow,
  type CaseStudy,
  type CaseStudyInput,
  createCaseStudy,
  deleteCaseStudy,
  listCaseStudies,
  updateCaseStudy,
} from "@/lib/casestudies";

const MAX_ROWS = 20;
const MAX_STEPS = 10;

function today(): string {
  return new Date().toISOString().slice(0, 10);
}

function emptyForm(): CaseStudyInput {
  return {
    code: "",
    issue: CASE_ISSUES[0],
    title: "",
    bureau: "CIBIL",
    scoreBefore: 600,
    scoreAfter: 700,
    reportDate: today(),
    found: "",
    result: "",
    rows: [{ account: "", status: "", flag: false }],
    steps: [""],
    published: true,
  };
}

function toForm(c: CaseStudy): CaseStudyInput {
  const { id: _id, ...rest } = c;
  return { ...rest, rows: c.rows.map((r) => ({ ...r })), steps: [...c.steps] };
}

export function CaseStudiesPage() {
  const router = useRouter();
  const [items, setItems] = useState<CaseStudy[] | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [editing, setEditing] = useState<{ id: number | null; form: CaseStudyInput } | null>(null);
  const [saving, setSaving] = useState(false);
  const [formError, setFormError] = useState<string | null>(null);
  const [reload, setReload] = useState(0);

  useEffect(() => {
    let cancelled = false;
    listCaseStudies()
      .then((list) => {
        if (cancelled) return;
        setItems(list);
        setError(null);
      })
      .catch((err: unknown) => {
        if (cancelled) return;
        if (err instanceof ApiError && err.status === 401) router.replace("/login");
        else setError(err instanceof Error ? err.message : "Could not load case studies.");
      });
    return () => {
      cancelled = true;
    };
  }, [router, reload]);

  function openNew() {
    setFormError(null);
    setEditing({ id: null, form: emptyForm() });
  }

  function openEdit(c: CaseStudy) {
    setFormError(null);
    setEditing({ id: c.id, form: toForm(c) });
  }

  async function save() {
    if (!editing) return;
    setSaving(true);
    setFormError(null);
    try {
      const body = {
        ...editing.form,
        rows: editing.form.rows.filter((r) => r.account.trim() || r.status.trim()),
        steps: editing.form.steps.filter((s) => s.trim()),
      };
      if (editing.id === null) await createCaseStudy(body);
      else await updateCaseStudy(editing.id, body);
      setEditing(null);
      setReload((n) => n + 1);
    } catch (err) {
      setFormError(err instanceof Error ? err.message : "Could not save the case study.");
    } finally {
      setSaving(false);
    }
  }

  async function remove(c: CaseStudy) {
    if (!window.confirm(`Delete case study ${c.code}? Students will no longer see it.`)) return;
    try {
      await deleteCaseStudy(c.id);
      setReload((n) => n + 1);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Could not delete the case study.");
    }
  }

  function setField<K extends keyof CaseStudyInput>(key: K, value: CaseStudyInput[K]) {
    setEditing((prev) => (prev ? { ...prev, form: { ...prev.form, [key]: value } } : prev));
  }

  function setRow(index: number, patch: Partial<CaseRow>) {
    setEditing((prev) => {
      if (!prev) return prev;
      const rows = prev.form.rows.map((r, i) => (i === index ? { ...r, ...patch } : r));
      return { ...prev, form: { ...prev.form, rows } };
    });
  }

  function setStep(index: number, value: string) {
    setEditing((prev) => {
      if (!prev) return prev;
      const steps = prev.form.steps.map((s, i) => (i === index ? value : s));
      return { ...prev, form: { ...prev.form, steps } };
    });
  }

  const form = editing?.form;

  return (
    <div className="flex flex-col gap-6">
      <div className="flex flex-col gap-4 md:flex-row md:items-end md:justify-between">
        <div>
          <p className="text-xs font-semibold uppercase tracking-wider text-indigo-600">Learning management</p>
          <h1 className="mt-1 text-3xl font-bold text-slate-900">Case studies</h1>
          <p className="mt-1 text-sm text-slate-500">
            Credit report examples for students. Published case studies appear in the student app.
          </p>
        </div>
        <button
          type="button"
          onClick={openNew}
          className="rounded-lg bg-indigo-600 px-4 py-2 text-sm font-semibold text-white hover:bg-indigo-700"
        >
          Add case study
        </button>
      </div>

      {error ? (
        <div role="alert" className="rounded-lg border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">{error}</div>
      ) : null}

      <div className="overflow-x-auto rounded-2xl border border-slate-200 bg-white shadow-sm">
        <table className="w-full text-left text-sm">
          <thead className="bg-slate-50 text-xs uppercase tracking-wider text-slate-500">
            <tr>
              <th className="px-4 py-3 font-semibold">Code</th>
              <th className="px-4 py-3 font-semibold">Issue</th>
              <th className="px-4 py-3 font-semibold">Title</th>
              <th className="px-4 py-3 font-semibold">Bureau</th>
              <th className="px-4 py-3 font-semibold">Score</th>
              <th className="px-4 py-3 font-semibold">Report date</th>
              <th className="px-4 py-3 font-semibold">Status</th>
              <th className="px-4 py-3 font-semibold"><span className="sr-only">Actions</span></th>
            </tr>
          </thead>
          <tbody>
            {items === null && !error ? (
              <tr><td colSpan={8} className="px-4 py-10 text-center text-slate-500">Loading case studies…</td></tr>
            ) : null}
            {items && items.length === 0 ? (
              <tr><td colSpan={8} className="px-4 py-10 text-center text-slate-500">No case studies yet. Add the first one.</td></tr>
            ) : null}
            {items?.map((c) => (
              <tr key={c.id} className="border-t border-slate-100">
                <td className="px-4 py-3 font-mono text-xs text-slate-700">{c.code}</td>
                <td className="px-4 py-3 text-slate-700">{c.issue}</td>
                <td className="px-4 py-3 font-semibold text-slate-900">{c.title}</td>
                <td className="px-4 py-3 text-slate-700">{c.bureau}</td>
                <td className="whitespace-nowrap px-4 py-3 text-slate-700">{c.scoreBefore} → {c.scoreAfter}</td>
                <td className="whitespace-nowrap px-4 py-3 text-slate-500">{c.reportDate}</td>
                <td className="px-4 py-3">
                  <span className={c.published ? "text-emerald-700" : "text-slate-500"}>
                    {c.published ? "Published" : "Draft"}
                  </span>
                </td>
                <td className="whitespace-nowrap px-4 py-3 text-right">
                  <button type="button" onClick={() => openEdit(c)} className="mr-2 rounded-lg border border-slate-300 px-3 py-1.5 text-sm font-medium text-slate-700 hover:bg-slate-50">
                    Edit
                  </button>
                  <button type="button" onClick={() => remove(c)} className="rounded-lg border border-red-200 px-3 py-1.5 text-sm font-medium text-red-700 hover:bg-red-50">
                    Delete
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {editing && form ? (
        <div className="fixed inset-0 z-50 flex items-start justify-center overflow-y-auto bg-slate-900/40 p-4">
          <div className="my-8 w-full max-w-3xl rounded-2xl bg-white p-6 shadow-xl">
            <div className="flex items-center justify-between">
              <h2 className="text-xl font-bold text-slate-900">{editing.id === null ? "New case study" : `Edit ${form.code}`}</h2>
              <button type="button" onClick={() => setEditing(null)} className="text-sm text-slate-500 hover:text-slate-800">Close</button>
            </div>

            <div className="mt-6 grid gap-4 md:grid-cols-2">
              <Field label="Case code" hint="Unique, for example CS-09">
                <input className={inputClass} value={form.code} onChange={(e) => setField("code", e.target.value)} />
              </Field>
              <Field label="Issue">
                <input className={inputClass} list="case-issues" value={form.issue} onChange={(e) => setField("issue", e.target.value)} />
                <datalist id="case-issues">
                  {CASE_ISSUES.map((i) => <option key={i} value={i} />)}
                </datalist>
              </Field>
              <Field label="Title" className="md:col-span-2">
                <input className={inputClass} value={form.title} onChange={(e) => setField("title", e.target.value)} />
              </Field>
              <Field label="Credit bureau">
                <input className={inputClass} value={form.bureau} onChange={(e) => setField("bureau", e.target.value)} />
              </Field>
              <Field label="Report date">
                <input type="date" className={inputClass} value={form.reportDate} onChange={(e) => setField("reportDate", e.target.value)} />
              </Field>
              <Field label="Score before">
                <input type="number" min={300} max={900} className={inputClass} value={form.scoreBefore} onChange={(e) => setField("scoreBefore", Number(e.target.value))} />
              </Field>
              <Field label="Score after">
                <input type="number" min={300} max={900} className={inputClass} value={form.scoreAfter} onChange={(e) => setField("scoreAfter", Number(e.target.value))} />
              </Field>
              <Field label="What was wrong" className="md:col-span-2">
                <textarea rows={3} className={inputClass} value={form.found} onChange={(e) => setField("found", e.target.value)} />
              </Field>
              <Field label="Result" className="md:col-span-2">
                <textarea rows={2} className={inputClass} value={form.result} onChange={(e) => setField("result", e.target.value)} />
              </Field>
            </div>

            <div className="mt-6">
              <p className="text-sm font-semibold text-slate-800">Credit report rows</p>
              <p className="text-xs text-slate-500">Tick &quot;Issue&quot; for the rows that show the problem. They appear in red.</p>
              <div className="mt-3 flex flex-col gap-2">
                {form.rows.map((r, i) => (
                  <div key={i} className="grid gap-2 md:grid-cols-[1fr_1fr_auto_auto] md:items-center">
                    <input className={inputClass} placeholder="Account" value={r.account} onChange={(e) => setRow(i, { account: e.target.value })} />
                    <input className={inputClass} placeholder="Status" value={r.status} onChange={(e) => setRow(i, { status: e.target.value })} />
                    <label className="flex items-center gap-2 text-sm text-slate-700">
                      <input type="checkbox" checked={r.flag} onChange={(e) => setRow(i, { flag: e.target.checked })} /> Issue
                    </label>
                    <button
                      type="button"
                      disabled={form.rows.length <= 1}
                      onClick={() => setField("rows", form.rows.filter((_, j) => j !== i))}
                      className="text-sm text-red-700 disabled:opacity-40"
                    >
                      Remove
                    </button>
                  </div>
                ))}
              </div>
              <button
                type="button"
                disabled={form.rows.length >= MAX_ROWS}
                onClick={() => setField("rows", [...form.rows, { account: "", status: "", flag: false }])}
                className="mt-3 text-sm font-semibold text-indigo-600 disabled:opacity-40"
              >
                + Add row
              </button>
            </div>

            <div className="mt-6">
              <p className="text-sm font-semibold text-slate-800">How it was fixed</p>
              <div className="mt-3 flex flex-col gap-2">
                {form.steps.map((s, i) => (
                  <div key={i} className="flex items-center gap-2">
                    <span className="w-6 text-sm text-slate-500">{i + 1}.</span>
                    <input className={inputClass} value={s} onChange={(e) => setStep(i, e.target.value)} />
                    <button
                      type="button"
                      disabled={form.steps.length <= 1}
                      onClick={() => setField("steps", form.steps.filter((_, j) => j !== i))}
                      className="text-sm text-red-700 disabled:opacity-40"
                    >
                      Remove
                    </button>
                  </div>
                ))}
              </div>
              <button
                type="button"
                disabled={form.steps.length >= MAX_STEPS}
                onClick={() => setField("steps", [...form.steps, ""])}
                className="mt-3 text-sm font-semibold text-indigo-600 disabled:opacity-40"
              >
                + Add step
              </button>
            </div>

            <label className="mt-6 flex items-center gap-2 text-sm text-slate-700">
              <input type="checkbox" checked={form.published} onChange={(e) => setField("published", e.target.checked)} />
              Published (visible to students)
            </label>

            {formError ? (
              <div role="alert" className="mt-4 rounded-lg border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">{formError}</div>
            ) : null}

            <div className="mt-6 flex justify-end gap-3">
              <button type="button" onClick={() => setEditing(null)} className="rounded-lg border border-slate-300 px-4 py-2 text-sm font-medium text-slate-700 hover:bg-slate-50">
                Cancel
              </button>
              <button
                type="button"
                disabled={saving}
                onClick={save}
                className="rounded-lg bg-indigo-600 px-4 py-2 text-sm font-semibold text-white hover:bg-indigo-700 disabled:opacity-50"
              >
                {saving ? "Saving…" : "Save case study"}
              </button>
            </div>
          </div>
        </div>
      ) : null}
    </div>
  );
}

const inputClass = "h-10 w-full rounded-lg border border-slate-300 px-3 text-sm focus:border-indigo-500 focus:outline-none";

function Field({ label, hint, className, children }: { label: string; hint?: string; className?: string; children: React.ReactNode }) {
  return (
    <label className={`flex flex-col gap-1 ${className ?? ""}`}>
      <span className="text-sm font-medium text-slate-700">{label}</span>
      {children}
      {hint ? <span className="text-xs text-slate-500">{hint}</span> : null}
    </label>
  );
}

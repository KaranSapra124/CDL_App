// Case studies the admin uploads for students. Mirrors the Go API responses.
import { apiGet, apiPost, apiSend } from "./api";

export type CaseRow = { account: string; status: string; flag: boolean };

export type CaseStudy = {
  id: number;
  code: string;
  issue: string;
  title: string;
  bureau: string;
  scoreBefore: number;
  scoreAfter: number;
  /** YYYY-MM-DD */
  reportDate: string;
  found: string;
  result: string;
  rows: CaseRow[];
  steps: string[];
  published: boolean;
};

export type CaseStudyInput = Omit<CaseStudy, "id">;

export const CASE_ISSUES = [
  "Late payment",
  "Settled account",
  "Written-off",
  "Wrong information",
  "High utilisation",
  "Too many enquiries",
];

export async function listCaseStudies(): Promise<CaseStudy[]> {
  const res = await apiGet<{ items: CaseStudy[] }>("/admin/case-studies");
  return res.items;
}

export function createCaseStudy(input: CaseStudyInput): Promise<CaseStudy> {
  return apiPost<CaseStudy>("/admin/case-studies", input);
}

export function updateCaseStudy(id: number, input: CaseStudyInput): Promise<CaseStudy> {
  return apiSend<CaseStudy>("PUT", `/admin/case-studies/${id}`, input);
}

export function deleteCaseStudy(id: number): Promise<{ status: string }> {
  return apiSend<{ status: string }>("DELETE", `/admin/case-studies/${id}`);
}

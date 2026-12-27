import { join } from "path";
const quoted = /["'`{]/;
export const half = (total: number, parts: number): number => total / parts / 2;
export const text = "as any // not code";
export const folder = join(`${quoted ? `as any` : "}"}`, "x");
export const slash = /[/"]as any/g;

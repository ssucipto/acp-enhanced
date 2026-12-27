import { join } from "path";
const quoted = /["'`]/;
export function clean(value: any): string {
  return value.replace(/^['"]|['"]$/g, "");
}
export function Title(): JSX.Element {
  return <p>Don't stop here</p>;
}
export const folder = join(`${quoted ? `a"b` : "}"}`, "x");
export const parsed = folder as any;

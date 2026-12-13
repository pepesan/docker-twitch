export function importeTotal(lineas: number[]): number {
  return lineas.reduce((a, b) => a + b, 0);
}

// Safe arithmetic evaluator (recursive descent). No eval(), no Function().
const FUNCS: Record<string, (x: number) => number> = {
  sqrt: Math.sqrt, sin: Math.sin, cos: Math.cos, tan: Math.tan,
  log: Math.log10, ln: Math.log, abs: Math.abs, exp: Math.exp,
};
const CONSTS: Record<string, number> = { pi: Math.PI, e: Math.E };

export function calculate(input: string): number {
  const src = input.toLowerCase().replace(/\s+/g, "");
  if (src.length === 0 || src.length > 200) throw new Error("Expression must be 1-200 characters");
  let i = 0;

  const peek = () => src[i];
  const expect = (c: string) => {
    if (src[i] !== c) throw new Error(`Expected '${c}' at position ${i}`);
    i++;
  };

  function parseExpr(): number {
    let v = parseTerm();
    while (peek() === "+" || peek() === "-") {
      const op = src[i++];
      const r = parseTerm();
      v = op === "+" ? v + r : v - r;
    }
    return v;
  }
  function parseTerm(): number {
    let v = parsePower();
    while (peek() === "*" || peek() === "/" || peek() === "%") {
      const op = src[i++];
      const r = parsePower();
      if (op === "*") v *= r;
      else if (op === "/") {
        if (r === 0) throw new Error("Division by zero");
        v /= r;
      } else v %= r;
    }
    return v;
  }
  function parsePower(): number {
    const base = parseUnary();
    if (peek() === "^") {
      i++;
      return Math.pow(base, parsePower()); // right-associative
    }
    return base;
  }
  function parseUnary(): number {
    if (peek() === "-") { i++; return -parseUnary(); }
    if (peek() === "+") { i++; return parseUnary(); }
    return parsePrimary();
  }
  function parsePrimary(): number {
    const c = peek();
    if (c === "(") {
      i++;
      const v = parseExpr();
      expect(")");
      return v;
    }
    if (c !== undefined && /[0-9.]/.test(c)) {
      const m = /^[0-9]*\.?[0-9]+(e[+-]?[0-9]+)?/.exec(src.slice(i)) ?? /^[0-9]+\.?/.exec(src.slice(i));
      if (!m) throw new Error(`Bad number at position ${i}`);
      i += m[0].length;
      return parseFloat(m[0]);
    }
    const id = /^[a-z]+/.exec(src.slice(i));
    if (id) {
      const name = id[0];
      i += name.length;
      if (name in CONSTS) return CONSTS[name]!;
      if (name in FUNCS) {
        expect("(");
        const v = parseExpr();
        expect(")");
        return FUNCS[name]!(v);
      }
      throw new Error(`Unknown name '${name}'`);
    }
    throw new Error(`Unexpected character at position ${i}`);
  }

  const result = parseExpr();
  if (i !== src.length) throw new Error(`Unexpected character at position ${i}`);
  if (!Number.isFinite(result)) throw new Error("Result is not a finite number");
  return result;
}

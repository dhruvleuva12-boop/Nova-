import { describe, it, expect } from "vitest";
import { calculate } from "../src/tools/calculator.js";

describe("calculate", () => {
  it("handles precedence and parentheses", () => {
    expect(calculate("2+3*4")).toBe(14);
    expect(calculate("(2+3)*4")).toBe(20);
  });
  it("supports power, functions and constants", () => {
    expect(calculate("2^3^2")).toBe(512);
    expect(calculate("sqrt(16)+abs(-2)")).toBe(6);
    expect(calculate("sin(pi/2)")).toBeCloseTo(1);
  });
  it("rejects division by zero and junk", () => {
    expect(() => calculate("1/0")).toThrow();
    expect(() => calculate("process.exit()")).toThrow();
    expect(() => calculate("2+")).toThrow();
    expect(() => calculate("")).toThrow();
  });
});

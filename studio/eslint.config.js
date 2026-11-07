import js from "@eslint/js";
import ts from "typescript-eslint";
export default ts.config(
  { ignores: ["dist/**", "release/**", "release-final/**", "release-lifecycle/**", "validation/lifecycle/**/profile/**", "desktop-resources/**", "electron/*.cjs", "node_modules/**", "runtime/**", "public/**"] },
  js.configs.recommended,
  ...ts.configs.recommended,
  {
    files: ["**/*.{mjs,js,ts,tsx}"],
    languageOptions: {
      globals: {
        process: "readonly",
        console: "readonly",
        Buffer: "readonly",
        URL: "readonly",
        setTimeout: "readonly",
        clearTimeout: "readonly",
        setInterval: "readonly",
        clearInterval: "readonly",
        fetch: "readonly",
        structuredClone: "readonly",
      },
    },
  },
);


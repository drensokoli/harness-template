// Design rules the linter can enforce. Spread into eslint.config.js:
//   import design from "./eslint.design.mjs"; export default [...base, ...design];
// Tokens and the theme files are the only place raw values may live.
const RAW_VALUE_MESSAGE =
  "Raw design value. Use a token from DESIGN.md (Tailwind theme class or CSS variable). New value? Add the token first.";
export default [
  {
    files: ["apps/**/src/**/*.{ts,tsx}", "packages/ui/src/**/*.{ts,tsx}"],
    ignores: ["**/tokens.*", "**/theme.*", "**/*.test.*", "**/*.stories.*"],
    rules: {
      "no-restricted-syntax": [
        "error",
        { selector: "Literal[value=/#[0-9a-fA-F]{3,8}\\b/]", message: RAW_VALUE_MESSAGE },
        { selector: "TemplateElement[value.raw=/#[0-9a-fA-F]{3,8}\\b/]", message: RAW_VALUE_MESSAGE },
        { selector: "Literal[value=/\\b(?:[a-z]+-)+\\[(?!var\\()[^\\]]+\\]/]", message: "Arbitrary Tailwind value (e.g. p-[7px], text-[#333]). " + RAW_VALUE_MESSAGE },
        { selector: "Literal[value=/\\brgba?\\(|\\bhsla?\\(/]", message: RAW_VALUE_MESSAGE },
        { selector: "JSXAttribute[name.name='style'] Property[key.name=/^(color|background|backgroundColor|fontFamily|fontSize|borderRadius|boxShadow|margin|padding)$/] > Literal", message: "Inline style with a design value. " + RAW_VALUE_MESSAGE },
        { selector: "CallExpression[callee.object.name='window'][callee.property.name=/^(alert|confirm|prompt)$/]", message: "Use the in-page dialog or a toast (docs/quality/UI.md §6)." },
        { selector: "Literal[value=/transition-all|transition:\\s*all/]", message: "Never transition all properties; list them (docs/quality/UI.md §9)." },
      ],
    },
  },
];

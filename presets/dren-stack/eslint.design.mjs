// Design rules the linter can enforce. Spread into eslint.config.js:
//   import design from "./eslint.design.mjs"; export default [...base, ...design];
// Tokens and the theme files are the only place raw values may live.
const RAW_VALUE_MESSAGE =
  "Raw design value. Use a token from DESIGN.md (Tailwind theme class or CSS variable). New value? Add the token first.";
const TOKENS = [
  { selector: "Literal[value=/#[0-9a-fA-F]{3,8}\\b/]", message: RAW_VALUE_MESSAGE },
  { selector: "TemplateElement[value.raw=/#[0-9a-fA-F]{3,8}\\b/]", message: RAW_VALUE_MESSAGE },
  { selector: "Literal[value=/\\b(?:[a-z]+-)+\\[(?!var\\()[^\\]]+\\]/]", message: "Arbitrary Tailwind value (e.g. p-[7px], text-[#333]). " + RAW_VALUE_MESSAGE },
  { selector: "Literal[value=/\\brgba?\\(|\\bhsla?\\(/]", message: RAW_VALUE_MESSAGE },
  { selector: "JSXAttribute[name.name='style'] Property[key.name=/^(color|background|backgroundColor|fontFamily|fontSize|borderRadius|boxShadow|margin|padding)$/] > Literal", message: "Inline style with a design value. " + RAW_VALUE_MESSAGE },
  { selector: "CallExpression[callee.object.name='window'][callee.property.name=/^(alert|confirm|prompt)$/]", message: "Use the in-page dialog or a toast (docs/quality/UI.md §6)." },
  { selector: "Literal[value=/transition-all|transition:\\s*all/]", message: "Never transition all properties; list them (docs/quality/UI.md §9)." },
];
// Feedback rules (docs/quality/FEEDBACK.md): the app always shows what it is doing.
const EMPTY_PROGRESS =
  "This throws the upload progress away, so the person sees nothing. Show it (docs/quality/FEEDBACK.md §3).";
const EMPTY_FN = ":matches(ArrowFunctionExpression, FunctionExpression):matches([body.type='BlockStatement'][body.body.length=0], [body.type='Identifier'][body.name='undefined'], [body.type='Literal'], [body.operator='void'])";
const PROGRESS = [
  { selector: `CallExpression[callee.name=/upload/i] > ${EMPTY_FN}.arguments`, message: EMPTY_PROGRESS },
  { selector: `CallExpression[callee.property.name=/upload/i] > ${EMPTY_FN}.arguments`, message: EMPTY_PROGRESS },
  { selector: `Property[key.name=/^on\\w*Progress$/] > ${EMPTY_FN}.value`, message: EMPTY_PROGRESS },
  { selector: `JSXAttribute[name.name=/^on\\w*Progress$/] > JSXExpressionContainer > ${EMPTY_FN}`, message: EMPTY_PROGRESS },
];
const ONE_UPLOADER = "Upload through the shared upload module (src/lib/upload), which shows progress, cancel and retry (docs/quality/FEEDBACK.md §3).";
const SCREENS = [
  { selector: "JSXOpeningElement[name.name='button']", message: "Use the shared Button: it has the pressed and busy states (docs/quality/FEEDBACK.md §1)." },
  { selector: "NewExpression[callee.name='XMLHttpRequest']", message: ONE_UPLOADER },
  { selector: "CallExpression[callee.property.name=/^(createUploadTask|uploadAsync|uploadToSignedUrl)$/]", message: ONE_UPLOADER },
];
const block = (files, rules, ignores = []) => ({
  files,
  ignores: ["**/tokens.*", "**/theme.*", "**/*.test.*", "**/*.stories.*", ...ignores],
  rules: { "no-restricted-syntax": ["error", ...rules] },
});
// A later block replaces the rule for its files, it does not add to it: list everything each needs.
export default [
  block(["apps/**/src/**/*.{ts,tsx}"], [...TOKENS, ...PROGRESS, ...SCREENS]),
  block(["packages/ui/src/**/*.{ts,tsx}"], [...TOKENS, ...PROGRESS]),
  block(["apps/**/src/lib/upload.{ts,tsx}", "apps/**/src/lib/upload/**"], [...TOKENS, ...PROGRESS]),
];

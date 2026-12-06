// Architecture boundaries as rules (the code-critic and the ratchet use them).
// Adjust the paths to specs/02-architecture.md; never loosen a rule to make a change pass.
/** @type {import('dependency-cruiser').IConfiguration} */
module.exports = {
  forbidden: [
    { name: "no-circular", severity: "error", from: {}, to: { circular: true } },
    { name: "core-is-pure", severity: "error", comment: "packages/core must not depend on apps, the database client or framework code",
      from: { path: "^packages/core" }, to: { path: "^(apps|packages/db|node_modules/(next|react|react-native|expo))" } },
    { name: "ui-no-db", severity: "error", comment: "UI never talks to the database directly",
      from: { path: "^(packages/ui|apps/web/src/components|apps/mobile/src)" }, to: { path: "^packages/db|node_modules/(postgres|pg|drizzle-orm)" } },
    { name: "packages-not-apps", severity: "error", from: { path: "^packages" }, to: { path: "^apps" } },
    { name: "no-deep-imports", severity: "warn", comment: "import other packages through their entry point",
      from: { path: "^(apps|packages)/([^/]+)" }, to: { path: "^packages/[^/]+/src/internal" } },
    { name: "no-orphans", severity: "warn", from: { orphan: true, pathNot: "\\.(d\\.ts|test\\.ts|int\\.test\\.ts|spec\\.ts|config\\.[cm]?[jt]s)$" }, to: {} },
  ],
  options: {
    doNotFollow: { path: "node_modules" },
    exclude: { path: "(^|/)(dist|\\.next|\\.turbo|coverage)/" },
    tsPreCompilationDeps: true,
    tsConfig: { fileName: "tsconfig.json" },
  },
};

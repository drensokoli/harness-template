/** @type {import('dependency-cruiser').IConfiguration} */
module.exports = {
  forbidden: [
    { name: "no-circular", severity: "error", from: {}, to: { circular: true } },
    { name: "lib-is-pure", severity: "error", comment: "src/lib must not import UI or routes",
      from: { path: "^src/lib" }, to: { path: "^src/(app|components)" } },
    { name: "components-no-db", severity: "error", comment: "components never touch the database",
      from: { path: "^src/components" }, to: { path: "^src/lib/db|node_modules/(@prisma/client|drizzle-orm|@neondatabase)" } },
  ],
  options: { doNotFollow: { path: "node_modules" }, tsPreCompilationDeps: true, tsConfig: { fileName: "tsconfig.json" } },
};

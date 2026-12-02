// Published RelaX build: dbis-uibk/relax, gh-pages commit 6dfafe6b2224e25f68168b7adcd3cd451568f0fb.
// Load the bundled algebra engine directly; the React page normally starts at entry 0.
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const root = path.resolve(__dirname, "..");
const source = fs.readFileSync(path.join(__dirname, "vendor", "relax.js"), "utf8");
const entry = "t(t.s=0)";
if (source.split(entry).length !== 2) throw new Error("Unexpected RelaX bundle entry");
vm.runInThisContext(source.replace(entry, "globalThis.loadRelax=t"));
const engine = loadRelax("./src/db/relalg.ts");
const group = fs.readFileSync(path.join(__dirname, "grupo.txt"), "utf8");
engine.c(group); // Parse the actual group in the group editor's grammar.
const relations = group.slice(group.indexOf("\n") + 1);
const questions = JSON.parse(fs.readFileSync(path.join(root, "consultas", "indice.json"), "utf8"));
const results = {};
for (const {id, algebra} of questions) {
    const tree = engine.a(relations + "\n" + algebra);
    const table = tree.getResult();
    results[id] = Array.from({length: table.getNumRows()}, (_, i) => table.getRow(i));
}
fs.mkdirSync(path.join(root, "evidencias"), {recursive: true});
fs.writeFileSync(path.join(root, "evidencias", "relax-resultados.json"), JSON.stringify(results, null, 2));

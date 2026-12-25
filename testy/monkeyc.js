// Czyta pliki Monkey C prawdziwym parserem i tłumaczy prosty podzbiór języka na JavaScript.
// To NIE zastępuje kompilatora Garmina: sprawdza składnię i logikę Model.mc.
const fs = require("fs");
// W Monkey C napisy porównuje się metodą equals.
if (!String.prototype.equals) Object.defineProperty(String.prototype, "equals", { value(x) { return String(this) === x; } });
const wtyczka = require("@markw65/prettier-plugin-monkeyc");

function drzewo(plik) {
  const t = fs.readFileSync(plik, "utf8");
  return wtyczka.parsers.monkeyc.parse(t, { filepath: plik, originalText: t });
}

function js(n, ctx) {
  const e = (x) => js(x, ctx);
  switch (n.type) {
    case "Program": return n.body.map(e).join("\n");
    case "ImportModule": case "Using": return "";
    case "EnumDeclaration":
      return n.body.members.map((m) => `const ${m.id.name} = ${e(m.init)};`).join("\n");
    case "ClassDeclaration": {
      const el = n.body.body.map((x) => x.item || x);
      const pola = new Set(), metody = new Set();
      for (const x of el) {
        if (x.type === "VariableDeclaration") x.declarations.forEach((d) => pola.add(nazwa(d.id)));
        else if (x.type === "FunctionDeclaration") metody.add(nazwa(x.id));
      }
      const c = { czlonkowie: new Set([...pola, ...metody]) };
      return `class ${nazwa(n.id)} {\n${el.map((x) => x.type === "VariableDeclaration"
        ? x.declarations.map((d) => `${nazwa(d.id)} = ${js(d.init, { czlonkowie: new Set() })};`).join("\n")
        : `${nazwa(x.id)}(${x.params.map(nazwa).join(",")}) ${js(x.body, c)}`).join("\n")}\n}`;
    }
    case "BlockStatement": return `{\n${n.body.map(e).join("\n")}\n}`;
    case "IfStatement": return `if (${e(n.test)}) ${e(n.consequent)}${n.alternate ? " else " + e(n.alternate) : ""}`;
    case "VariableDeclaration": return n.declarations.map((d) => `let ${nazwa(d.id)} = ${d.init ? e(d.init) : "null"};`).join("\n");
    case "ReturnStatement": return `return ${n.argument ? e(n.argument) : ""};`;
    case "ExpressionStatement": return e(n.expression) + ";";
    case "AssignmentExpression": return `${e(n.left)} ${n.operator} ${e(n.right)}`;
    case "BinaryExpression": case "LogicalExpression": {
      const op = { "==": "===", "!=": "!==" }[n.operator] || n.operator;
      return `(${e(n.left)} ${op} ${e(n.right)})`;
    }
    case "UnaryExpression": return `${n.operator}${e(n.argument)}`;
    case "ConditionalExpression": return `(${e(n.test)} ? ${e(n.consequent)} : ${e(n.alternate)})`;
    case "ParenthesizedExpression": return `(${e(n.expression)})`;
    case "MemberExpression": return `${e(n.object)}.${nazwa(n.property)}`;
    case "CallExpression": return `${e(n.callee)}(${n.arguments.map(e).join(",")})`;
    case "Identifier": return ctx.czlonkowie.has(n.name) ? `this.${n.name}` : n.name;
    case "Literal": return n.value === null ? "null" : typeof n.value === "string" ? n.raw : String(n.value);
    default: throw new Error("Nieobsługiwana konstrukcja: " + n.type);
  }
}
const nazwa = (x) => x.name || x.left?.name || x.id?.name || nazwa(x.argument || x.left);

function wczytajModel(plik) {
  const kod = js(drzewo(plik), { czlonkowie: new Set() });
  const stale = [...kod.matchAll(/^const (\w+)/gm)].map((x) => x[1]);
  return new Function(kod + `\nreturn { Model, ${stale.join(", ")} };`)();
}
module.exports = { drzewo, wczytajModel };

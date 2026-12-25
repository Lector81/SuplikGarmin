// Czyta pliki Monkey C prawdziwym parserem i tłumaczy prosty podzbiór języka na JavaScript.
// To NIE zastępuje kompilatora Garmina: sprawdza składnię i logikę Model.mc.
const fs = require("fs");
// W Monkey C napisy porównuje się metodą equals.
if (!String.prototype.equals) Object.defineProperty(String.prototype, "equals", { value(x) { return String(this) === x; } });
const dodaj = (typ, n, f) => { if (!typ.prototype[n]) Object.defineProperty(typ.prototype, n, { value: f }); };
dodaj(String, "dlugosc", function () { return this.length; });
dodaj(String, "find", function (x) { const i = this.indexOf(x); return i < 0 ? null : i; });
dodaj(String, "toCharArray", function () { return [...this].map((z) => ({ toNumber: () => z.codePointAt(0) })); });
dodaj(String, "toNumber", function () { return parseInt(this, 10); });
dodaj(Number, "toChar", function () { return String.fromCharCode(this); });
dodaj(Array, "size", function () { return this.length; });
dodaj(Array, "add", function (x) { this.push(x); });
const wtyczka = require("@markw65/prettier-plugin-monkeyc");

const ODZIEDZICZONE = {};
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
      if (n.superClass) {
        // Klasy ekranów (podgląd): pola nadklasy z naszych plików też należą do "this".
        const nad = e(n.superClass);
        for (const x of ODZIEDZICZONE[nad] || []) c.czlonkowie.add(x);
        ODZIEDZICZONE[nazwa(n.id)] = [...c.czlonkowie];
        c.nadklasa = nad;
      }
      const poczatek = n.superClass
        ? `extends ${c.nadklasa} {\nconstructor(...a) { super(); if (new.target === ${nazwa(n.id)}) this.initialize(...a); }` : "{";
      return `class ${nazwa(n.id)} ${poczatek}\n${el.map((x) => x.type === "VariableDeclaration"
        ? x.declarations.map((d) => `${nazwa(d.id)} = ${d.init ? js(d.init, { czlonkowie: new Set() }) : "null"};`).join("\n")
        : `${nazwa(x.id)}(${x.params.map(nazwa).join(",")}) ${js(x.body, c)}`).join("\n")}\n}`;
    }
    case "BlockStatement": return `{\n${n.body.map(e).join("\n")}\n}`;
    case "IfStatement": return `if (${e(n.test)}) ${e(n.consequent)}${n.alternate ? " else " + e(n.alternate) : ""}`;
    case "VariableDeclaration": return n.declarations.map((d) => `let ${nazwa(d.id)} = ${d.init ? e(d.init) : "null"};`).join("\n");
    case "ReturnStatement": return `return ${n.argument ? e(n.argument) : ""};`;
    case "ExpressionStatement": return e(n.expression) + ";";
    case "AssignmentExpression": return `${e(n.left)} ${n.operator} ${e(n.right)}`;
    case "BinaryExpression": case "LogicalExpression": {
      if (n.operator === "as") return e(n.left);
      if (n.operator === "has") return `("${nazwa(n.right.argument)}" in ${e(n.left)})`;
      const op = { "==": "===", "!=": "!==" }[n.operator] || n.operator;
      return n.operator === "/" ? `Math.trunc(${e(n.left)} / ${e(n.right)})` : `(${e(n.left)} ${op} ${e(n.right)})`;
    }
    case "UnaryExpression": return `${n.operator}${e(n.argument)}`;
    case "ConditionalExpression": return `(${e(n.test)} ? ${e(n.consequent)} : ${e(n.alternate)})`;
    case "ParenthesizedExpression": return `(${e(n.expression)})`;
    case "MemberExpression":
      if (n.computed) return `${e(n.object)}[${e(n.property)}]`;
      return `${e(n.object)}.${nazwa(n.property) === "length" ? "dlugosc" : nazwa(n.property)}`;
    case "ArrayExpression": return `[${n.elements.map(e).join(", ")}]`;
    case "WhileStatement": return `while (${e(n.test)}) ${e(n.body)}`;
    case "ForStatement": return `for (${e(n.init).replace(/;$/, "")}; ${e(n.test)}; ${e(n.update)}) ${e(n.body)}`;
    case "UpdateExpression": return `${e(n.argument)}${n.operator}`;
    case "BreakStatement": return "break;";
    case "ModuleDeclaration": {
      const f = n.body.body.map((x) => x.item || x).filter((x) => x.type === "FunctionDeclaration");
      return `const ${nazwa(n.id)} = (() => {\n${f.map((x) => `function ${nazwa(x.id)}(${x.params.map(nazwa).join(",")}) ${e(x.body)}`).join("\n")}\nreturn { ${f.map((x) => nazwa(x.id)).join(", ")} };\n})();`;
    }
    case "NewExpression": return `new ${e(n.callee)}(${n.arguments.map(e).join(",")})`;
    case "CallExpression":
      if (ctx.nadklasa && n.callee.type === "MemberExpression" && nazwa(n.callee.property) === "initialize" && ctx.nadklasa.endsWith(nazwa(n.callee.object)))
        return `super.initialize?.(${n.arguments.map(e).join(",")})`;
      return `${e(n.callee)}(${n.arguments.map(e).join(",")})`;
    case "Identifier": return ctx.czlonkowie.has(n.name) ? `this.${n.name}` : n.name;
    case "Literal": return n.value === null ? "null" : typeof n.value === "string" ? n.raw : String(n.value);
    default: throw new Error("Nieobsługiwana konstrukcja: " + n.type);
  }
}
const nazwa = (x) => x.name || x.left?.name || x.id?.name || nazwa(x.argument || x.left);

function wczytajModel(...pliki) {
  const kod = pliki.map((p) => js(drzewo(p), { czlonkowie: new Set() })).join("\n");
  const stale = [...kod.matchAll(/^const (\w+)/gm)].map((x) => x[1]);
  return new Function(kod + `\nreturn { Model, Parser: typeof Parser === "undefined" ? null : Parser, ${stale.join(", ")} };`)();
}
module.exports = { drzewo, wczytajModel, js };

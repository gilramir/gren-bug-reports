// Prints the line of src/Main.gren that holds "greeting =" as the file has
// it and as the source map's sourcesContent has it.
const fs = require("fs");
const js = fs.readFileSync(process.argv[2], "utf8");
const map = JSON.parse(Buffer.from(js.split("base64,").pop().trim(), "base64").toString("utf8"));
const content = map.sourcesContent[map.sources.indexOf("Main")];
const line = (text) => text.split("\n").find((l) => l.includes("caf") || l.includes('"c'));
console.log("in the file:     " + line(fs.readFileSync("src/Main.gren", "utf8")));
console.log("in the map:      " + line(content));

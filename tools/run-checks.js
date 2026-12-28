// Runs inside mongosh. Started by "day check"; do not run it directly.
// Works only in its own database (adb_check_day01, ...). A "use" line in
// answer.js really does switch the database, so such files are refused, and
// _checkDb (never "db") is what gets cleared. Otherwise the student's own
// database could be deleted.

var _nn = process.env.DAY_NN;
var _folder = "days/day-" + _nn + "/";
var _failed = 0;

var _checkDb = db.getSiblingDB("adb_check_day" + _nn);
db = _checkDb;

function _show(value) {
  var text = JSON.stringify(value);
  if (text === undefined) return "nothing";
  return text.length > 100 ? text.slice(0, 100) + "..." : text;
}

// Passed to each check_ function in check.js.
function _newTester() {
  return {
    problems: [],
    ok: function (condition, problem) {
      if (!condition) this.problems.push(problem);
    },
    equal: function (what, actual, expected) {
      if (actual !== expected) {
        this.problems.push(what + ": expected " + _show(expected) + ", got " + _show(actual));
      }
    }
  };
}

// Turns a query result into a list. Gives null when nothing usable was returned.
function rowsOf(result) {
  if (result && typeof result.toArray === "function") return result.toArray();
  return Array.isArray(result) ? result : null;
}

var _loaded = false;
var _source = require("fs").readFileSync(_folder + "answer.js", "utf8");
var _code = _source.replace(/\/\*[\s\S]*?\*\//g, "").replace(/\/\/.*/g, "");
if (/(^|[\n;{}])\s*use[ \t(]|getSiblingDB|\bdb\s*=[^=]/.test(_code)) {
  _failed = 1;
  print("Nothing was checked. Remove the 'use ...' line from answer.js.");
  print("  The checker chooses the database for you.");
} else try {
  load(_folder + "answer.js");
  _loaded = true;
} catch (e) {
  _failed = 1;
  print("answer.js has an error, so nothing was checked:");
  print("  " + e.message.replace(/\x1b\[[0-9;]*m/g, "").trim());
  print("  Look for a missing bracket or comma.");
}

if (_loaded) {
  load(_folder + "check.js");

  for (var _i = 0; _i < QUESTIONS.length; _i++) {
    var _q = QUESTIONS[_i];
    var _t = _newTester();
    try {
      db = _checkDb;
      _checkDb.dropDatabase();
      load(_folder + "data.js"); // fresh copy: inserting adds _id to the records
      globalThis["check_" + _q.name](_t);
    } catch (e) {
      _t.problems.push("Error: " + e.message);
    }
    print((_t.problems.length ? "FAIL  " : "PASS  ") + _q.name + "  " + _q.title);
    for (var _j = 0; _j < _t.problems.length; _j++) print("        " + _t.problems[_j]);
    if (_t.problems.length) _failed++;
  }
  _checkDb.dropDatabase();
  print("");
  print((QUESTIONS.length - _failed) + " of " + QUESTIONS.length + " questions passed.");
}

quit(_failed ? 10 : 0);

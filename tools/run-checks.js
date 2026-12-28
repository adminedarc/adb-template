// Runs inside mongosh. Started by "day check"; do not run it directly.
// Works only in its own database (adb_check_day01, ...), so a student's
// REVAUniversity database is never cleared.

var _nn = process.env.DAY_NN;
var _folder = "days/day-" + _nn + "/";
var _failed = 0;

db = db.getSiblingDB("adb_check_day" + _nn);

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
try {
  load(_folder + "answer.js");
  _loaded = true;
} catch (e) {
  _failed = 1;
  print("answer.js has an error, so nothing was checked:");
  print("  " + e.message);
  print("  Look for a missing bracket or comma. Do not write 'use ...' in this file.");
}

if (_loaded) {
  load(_folder + "check.js");

  for (var _i = 0; _i < QUESTIONS.length; _i++) {
    var _q = QUESTIONS[_i];
    var _t = _newTester();
    try {
      db.dropDatabase();
      load(_folder + "data.js"); // fresh copy: inserting adds _id to the records
      globalThis["check_" + _q.name](_t);
    } catch (e) {
      _t.problems.push("Error: " + e.message);
    }
    print((_t.problems.length ? "FAIL  " : "PASS  ") + _q.name + "  " + _q.title);
    for (var _j = 0; _j < _t.problems.length; _j++) print("        " + _t.problems[_j]);
    if (_t.problems.length) _failed++;
  }
  db.dropDatabase();
  print("");
  print((QUESTIONS.length - _failed) + " of " + QUESTIONS.length + " questions passed.");
}

quit(_failed ? 10 : 0);

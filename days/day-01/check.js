// Visible checks for Day 1. Each check starts with an empty database.
var QUESTIONS = [
  { name: "q1", title: "Insert five students" },
  { name: "q2", title: "Display all records" },
  { name: "q3", title: "Count the records" }
];

function check_q1(t) {
  q1();
  var rows = db.student.find().toArray();
  t.equal("Number of records in student", rows.length, DATA.length);
  if (rows.length === 0) return;
  for (var i = 0; i < DATA.length; i++) {
    var want = DATA[i];
    var got = null;
    for (var j = 0; j < rows.length; j++) {
      if (String(rows[j].rollNo) === String(want.rollNo)) got = rows[j];
    }
    if (!got) {
      t.ok(false, "No record has rollNo " + want.rollNo);
      continue;
    }
    for (var field in want) t.equal("rollNo " + want.rollNo + ", " + field, got[field], want[field]);
  }
}

function check_q2(t) {
  db.student.insertMany(DATA);
  var rows = rowsOf(q2());
  if (rows === null) {
    t.ok(false, "No records were returned. Did you write return?");
    return;
  }
  t.equal("Number of records displayed", rows.length, DATA.length);
}

function check_q3(t) {
  db.student.insertMany(DATA);
  t.equal("Count", q3(), DATA.length);
  // One more record, so that "return 5" does not pass.
  db.student.insertOne({ rollNo: 106, name: "Divya", department: "CSE", age: 20, marks: 81 });
  t.equal("Count after adding one more record", q3(), DATA.length + 1);
}

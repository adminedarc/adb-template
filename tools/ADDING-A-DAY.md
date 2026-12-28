# For the course team: adding a Day

Students can read this repository and its full history. Never put solutions, unknown programs or hidden test data here.

1. Copy `days/day-01` to `days/day-02`.
2. `task.md`: write the questions, the data and the expected results.
3. `answer.js`: one empty function for each question: `q1`, `q2` and so on.
4. `data.js`: the records, in `DATA`.
5. `check.js`: list the questions in `QUESTIONS`, and write one `check_q1(t)` function for each.
6. Test with a correct answer, an empty answer and a hard-coded answer. Then empty `answer.js` again before you commit.

Inside a check:

| Use | For |
|---|---|
| `t.equal("Count", actual, expected)` | Comparing numbers or text |
| `t.ok(condition, "What is wrong")` | Any other condition |
| `rowsOf(q2())` | Turning a query result into a list. It is `null` if nothing was returned. |

- Every check starts with an empty database, so insert the records that the question needs.
- Use `for` loops around database commands, not `forEach` or `map`.
- Change the data and check a second time where a fixed answer such as `return 5` could pass.

Before giving the template to students, put its public address in `tools/template-url.txt`. `.\day update` needs it.

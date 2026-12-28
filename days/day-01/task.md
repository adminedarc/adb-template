# Day 1: Create, insert, display and count

**You will learn to:** create a database, insert several records, display them and count them.

MongoDB stores records (*documents*) in a *collection*. A collection does the job of a table in SQL.

## Step 1. Try it in the shell

Open a terminal, type `mongosh`, and create the database:

```
use REVAUniversity
```

MongoDB creates the database when the first record is inserted, so it will not show in `show dbs` yet.

## Step 2. Write your answers

Edit `answer.js` in this folder. Write each answer inside its function. Do not write `use` in that file.

**Q1.** Insert these five students into the collection `student`, with one command.

| rollNo | name | department | age | marks |
|---|---|---|---|---|
| 101 | Rahul | CSE | 20 | 85 |
| 102 | Priya | ECE | 21 | 90 |
| 103 | Amit | CSE | 20 | 78 |
| 104 | Sneha | IT | 22 | 95 |
| 105 | Kiran | MECH | 21 | 72 |

Use the column headings as field names. `rollNo`, `age` and `marks` are numbers, so do not put them in quotes.

**Q2.** Display all the records in `student`.

**Q3.** Count the records in `student`. Expected result with the data above: `5`

For Q2 and Q3, put `return` in front of your command so that the result can be checked.

## Step 3. Check and submit

```
.\day check 1
.\day submit 1
```

On Mac or Linux, type `./day` in place of `.\day`.

## Think about it

In the shell, run your `insertMany` command twice, then count again. What is the count, and why did MongoDB allow it?

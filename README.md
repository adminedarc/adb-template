# Advanced Database: practice repository

You use this one repository for the whole semester. Each folder in `days` is one Day's work.

## 1. Install (once)

1. [Git](https://git-scm.com/downloads)
2. [VS Code](https://code.visualstudio.com/)
3. [MongoDB Community Server](https://www.mongodb.com/try/download/community). On Windows, keep "Install MongoDB as a Service" ticked.
4. [MongoDB Shell (mongosh)](https://www.mongodb.com/try/download/shell)

Close and reopen the terminal after installing.

## 2. Get your repository (once)

Accept the invitation from GitHub, open your repository page, choose **Code**, copy the address, then run:

```
git clone <address>
```

Open the new folder in VS Code. Do not use "Download ZIP", because you cannot submit from it.

## 3. Work on a Day

1. Read `days/day-01/task.md`.
2. Write your answers in `days/day-01/answer.js`. This is the only file you edit.
3. In the VS Code terminal, run the commands below.

| Command | What it does |
|---|---|
| `.\day check 1` | Checks your Day 1 answers |
| `.\day submit 1` | Checks Day 1, then submits it |
| `.\day status` | Shows what you have submitted |
| `.\day update` | Gets corrections from the course team. Your answers are not changed. |

On Mac or Linux, type `./day` in place of `.\day`.

## Rules

- **Submit a Day only when you can write it without help.** Submitted programs can be set in your lab test.
- **You can submit two Days on one date.** Correcting a Day you have already submitted does not count.
- Submissions are timed by GitHub, not by your laptop.
- The list of accepted Days in Moodle is the official one.

## Problems

| Message | What to do |
|---|---|
| mongosh is not installed | Install it (step 1), then reopen the terminal |
| The checks could not run | Start MongoDB. On Windows: open **Services** and start **MongoDB Server**. |
| GitHub could not be reached | Check the internet, then sign in to GitHub when asked |
| GitHub has work that differs from this laptop | You have used two computers. Ask your teacher. |
| MongoDB cannot be installed on your laptop | Create a free MongoDB Atlas database. Save its connection address, on one line, in a file named `mongo-uri.txt` in this folder. Git ignores that file. |

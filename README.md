# Advanced Database: practice repository

You use this one repository for the whole semester. Each folder in `days` is one Day's work.

## 1. Start

First accept the invitation from GitHub (once). Then use one of these two ways.

### With the practice drive

It looks and works the same as the lab test, so use it if you can.

1. Connect the USB drive, start the laptop from it, and choose **Wi-Fi** if you have no network cable.
2. Type your student ID and press **Start**.
3. The first time, a code appears. On your phone, open `github.com/login/device`, sign in to GitHub and type the code.
4. VS Code opens with this repository, and new Days are already in it.
5. When you stop, press **Finish**, then **Shut down**.

Your files are saved on the drive every 15 seconds, and copied to GitHub every 5 minutes. **This is not a submission.** You submit a Day with the command below. After a restart, your files are there but the database is empty.

### With your own Windows, Mac or Linux

1. Install [Git](https://git-scm.com/downloads), [VS Code](https://code.visualstudio.com/), [MongoDB Community Server](https://www.mongodb.com/try/download/community) and [mongosh](https://www.mongodb.com/try/download/shell). On Windows, keep "Install MongoDB as a Service" ticked.
2. Open your repository page on GitHub, choose **Code**, copy the address, and run `git clone <address>` in a new terminal. Do not use "Download ZIP", because you cannot submit from it.
3. Open the new folder in VS Code.
4. Run `./day update` each week to get the new Days.

## 2. Work on a Day

1. Read `days/day-01/task.md`.
2. Write your answers in `days/day-01/answer.js`. This is the only file you edit.
3. In the VS Code terminal, run the commands below.

| Command | What it does |
|---|---|
| `./day check 1` | Checks your Day 1 answers |
| `./day submit 1` | Checks Day 1, then submits it |
| `./day status` | Shows what you have submitted |
| `./day update` | Gets new Days and corrections. Your answers are not changed. |

In a lab test, `./day check` works the same. There is nothing to submit.

## Rules

- **Submit a Day only when you can write it without help.** Submitted programs can be set in your lab test.
- **You can submit two Days on one date.** Correcting a Day you have already submitted does not count.
- Submissions are timed by GitHub, not by your laptop.
- The list of accepted Days in Moodle is the official one.

## Problems

| Message | What to do |
|---|---|
| mongosh is not installed | Install it, then reopen the terminal |
| The checks could not run | Start MongoDB. On Windows: open **Services** and start **MongoDB Server**. On the practice drive, wait a few seconds and try again. |
| GitHub could not be reached | Check the internet, then try again |
| GitHub has work that differs from this laptop | You have used two computers. On the practice drive, restart and sign in again. On your own system, ask your teacher. |
| `./day` is not recognized | You are in the old Command Prompt. Use the terminal inside VS Code. |
| MongoDB cannot be installed on your laptop | Use the practice drive, or create a free MongoDB Atlas database. Save its connection address, on one line, in a file named `mongo-uri.txt` in this folder. Git ignores that file. |

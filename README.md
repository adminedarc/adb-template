# Advanced Database: practice repository

You use this one repository for the whole semester. Each folder in `days` is one Day's work.

## 1. Start

First accept the invitation from GitHub (once). Then use one of these two ways.

### With Docker (use this if you can)

It has the same tools as the lab test. You need Windows 10 or 11, a Mac or Linux, with 8 GB of memory and about 10 GB of free disk space. **Do steps 1 to 4 at home before the first tutorial.**

1. Install [Git](https://git-scm.com/downloads), [Docker Desktop](https://www.docker.com/products/docker-desktop/) and [VS Code](https://code.visualstudio.com/). In VS Code, install the extension **Dev Containers** from Microsoft.
2. Start Docker Desktop and wait until it says that the engine is running.
3. Open your repository page on GitHub, choose **Code**, copy the address, and run `git clone <address>` in a new terminal. A browser opens so that you can sign in to GitHub.
4. Open the new folder in VS Code and choose **Reopen in Container**. The first time, it downloads the tools. Use a good connection.
After this, start Docker Desktop first, then open the folder in VS Code. Submitting needs the internet. On college Wi-Fi, log in to its web page first. After a restart, your files are there but the database is empty.

### Without Docker

1. Install [Git](https://git-scm.com/downloads), [VS Code](https://code.visualstudio.com/), [MongoDB Community Server](https://www.mongodb.com/try/download/community) and [mongosh](https://www.mongodb.com/try/download/shell). On Windows, keep "Install MongoDB as a Service" ticked.
2. Open your repository page on GitHub, choose **Code**, copy the address, and run `git clone <address>` in a new terminal. Do not use "Download ZIP", because you cannot submit from it.
3. Open the new folder in VS Code.

If VS Code asks to reopen the folder in a container, ignore it.

### New Days and corrections

They arrive by themselves each time you open the folder in Docker, and before your first command if you work without Docker. You see a short note about what is new. Without internet, continue with the files you have.

- Your answers are never lost. Edit only `answer.js`, because changes to the other course files are undone.
- `answer.new.js` appears if the course team changed the empty answer file after you began. Compare it with yours.
- `answer.other.js` appears if you used two computers. It is the older answer from this one.

## 2. Work on a Day

1. Read `days/day-01/task.md`.
2. Write your answers in `days/day-01/answer.js`. This is the only file you edit.
3. In the VS Code terminal, run the commands below.

| Command | What it does |
|---|---|
| `./day check 1` | Checks your Day 1 answers |
| `./day submit 1` | Checks Day 1, then submits it |
| `./day status` | Shows what is due, what you must repeat and what you have submitted |
| `./day update` | Gets new Days and corrections now. You rarely need it. |

In a lab test, `./day check` works the same. There is nothing to submit.

## Rules

- **Submit a Day only when you can write it without help.** Submitted programs can be set in your lab test.
- **You can submit two Days on one date,** new and repeated together. Correcting a Day you have already submitted does not count.
- **You may have to repeat a week.** You then get empty answer files for it, and your old answers are in the folder `old`. Submit the Days again in the same way.
- Submissions are timed by GitHub, not by your laptop.
- The list of accepted Days in Moodle is the official one.

## Problems

| Message | What to do |
|---|---|
| mongosh is not installed | Install it, then reopen the terminal |
| The checks could not run | Start MongoDB. With Docker, run `start-database`. Without Docker, on Windows, open **Services** and start **MongoDB Server**. |
| GitHub could not be reached | Check the internet, then try again |
| GitHub has work that differs from this laptop | You have used two computers. Ask your teacher. |
| `./day` is not recognized | You are in the old Command Prompt. Use the terminal inside VS Code. |
| Docker says that virtualization is not enabled | It must be turned on in the laptop's BIOS. Ask your teacher for help, or work without Docker. |
| MongoDB cannot be installed on your laptop | Use Docker, or create a free MongoDB Atlas database. Save its connection address, on one line, in a file named `mongo-uri.txt` in this folder. Git ignores that file. |

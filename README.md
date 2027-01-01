# Advanced Database: practice repository

You use this one repository for the whole semester. Each folder in `days` is one Day's work.

## 1. Start

You need a Windows 10 or 11 laptop with 3 GB of free disk space, and a GitHub account that your teacher knows.

1. Copy the folder **REVA-Practice-Setup** from your teacher's USB drive to your laptop, and open **Setup** in it. It makes an icon on your desktop.
2. Open **REVA Practice** on the desktop. The first time, sign in to GitHub when it asks. Only this step needs the internet.

Every time after that, open **REVA Practice**. The editor and the database start together. The database is empty at each start, as in the lab test.

On a Mac or Linux, see [Other laptops](#other-laptops).

### New Days and corrections

They arrive by themselves when there is internet. You see a short note about what is new. Without internet, continue with the files you have.

- Your answers are never lost. Edit only `answer.js`, because changes to the other course files are undone.
- `answer.new.js` appears if the course team changed the empty answer file after you began. Compare it with yours.
- `answer.other.js` appears if you used two computers. It is the older answer from this one.

## 2. Work on a Day

1. Read `days/day-01/task.md`.
2. Write your answers in `days/day-01/answer.js`. This is the only file you edit.
3. Use the buttons **Check** and **Submit** at the bottom left. They type the commands below for you, and the lab test uses the same commands.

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

### Without internet

Everything works without internet, also submitting. The bar at the bottom shows **Saved here, waiting to be sent**, and your work is sent by itself when there is internet and REVA Practice is open. On college Wi-Fi, log in to its web page first.

**The date that counts is the date when GitHub receives your work.** Do not wait for the last day. At most two new Days are sent on one date.

## Problems

| Message | What to do |
|---|---|
| The checks could not run | Close the editor and open **REVA Practice** again |
| There is no connection to GitHub | Nothing. Your work is saved and is sent later. |
| GitHub has work that differs from this laptop | You have used two computers. Ask your teacher. |
| practice.zip was not copied completely | Copy it from the USB drive again |

## Other laptops

On a Mac or Linux, or if you already use Docker:

1. Install [Git](https://git-scm.com/downloads), [Docker Desktop](https://www.docker.com/products/docker-desktop/) and [VS Code](https://code.visualstudio.com/) with the extension **Dev Containers** from Microsoft.
2. Accept the invitation from GitHub. Open your repository page, choose **Code**, copy the address, and run `git clone <address>` in a terminal.
3. Start Docker Desktop, open the new folder in VS Code, and choose **Reopen in Container**.

There are no buttons here. Use the commands in the terminal. You can also use a lab PC.

# 12. Notes: markdown, history, PDFs, and your phone

[← Neovim](11-neovim.md) · [Back to start](README.md) · Next: [Drive backup →](13-drive-backup.md)

Your notes are plain markdown files in a **git repo at `~/Notes`**, backed up to a **private GitHub repo**. You write them in Neovim, turn them into PDFs or slides with pandoc, read them in zathura, and can edit them from your Android phone. Later, a personal website can publish the ones you mark public.

> **Markdown**: plain text with light formatting (`# Heading`, `**bold**`, `- list`). **Front matter**: a small block at the top of a note, between two `---` lines, holding facts about the note (title, date, tags, public or not). **pandoc**: a converter that turns markdown into PDF, slides and more.

## The idea

```mermaid
flowchart LR
    subgraph MAC["The M2"]
        NV["Neovim<br/>(nt, note, Space n…)"]:::source --> REPO["~/Notes<br/>(git repo)"]:::step
        REPO --> PDF["PDFs and slides<br/>(pdf/, presentation/)"]:::output
    end
    PHONE["Android phone<br/>(Termux)"]:::source -->|"SSH over Tailscale"| NV
    REPO <-->|"notes save / notes sync"| GH["GitHub<br/>(private repo)"]:::step
    GH -.->|"later: public notes only"| WEB["Your website"]:::output
    classDef source fill:#dbeafe,stroke:#1d4ed8,color:#0b1b3f
    classDef step fill:#f1f5f9,stroke:#64748b,color:#1e293b
    classDef output fill:#dcfce7,stroke:#15803d,color:#052e16
```

- **Git gives you history.** Every `notes save` records a version. You can see how any note changed, and get back anything you deleted.
- **GitHub is the backup**, and later the source the website reads from.
- **PDFs are made from notes, not stored.** Git ignores them; they're rebuilt whenever you save a note.
- **Google Drive keeps your books** (`bs`) and your notes from before November 2026, as an archive.
- **Private until public.** A note goes on the website only if its front matter says `public: true`. Forgetting the flag keeps a note private, which is the safe mistake.

Why not keep the notes in Google Drive and add git there? Drive syncs git's internal files one at a time and can corrupt the history. A notes folder outside Drive, pushed to GitHub, avoids that.

## What a note looks like

```markdown
---
title: "Go channels"
author: "Youngjae Lim"
date: "2026-11-19"
tags: [go, concurrency]
public: false
---

# Go channels

Text, lists, code blocks…
See also [Go tips](tips.md). ![diagram](images/channels.png)
```

- **`public: false`** (the default `notes` writes): private. Change it to `true` when you want the note on your website.
- **Links between notes** are ordinary markdown links to the other file: `[text](other-note.md)` or `[text](../go/tips.md)`. In Neovim, start typing `[text](` and the markdown language server (marksman) suggests files; `gd` on a link opens the note it points to.
- **Images:** small ones (under about 1 MB: screenshots, diagrams) go next to the note or in `attachments/`, linked with `![alt](path)`. Big files (videos, large PDFs) don't belong in git. Leave them out for now; when the website exists, they'll go to Cloudflare R2 and the note will link to them.
- **Folders:** `daily/` holds daily notes (a private journal). Everything else is grouped by topic, in folders you choose (`go/`, `books/reading/`…).

## Everyday use

| In the terminal | Does |
|---|---|
| `nt` | open today's daily note (`daily/2026-11-19.md`) at the end, ready to type |
| `note` | create or open a note: asks for a folder and a name |
| `omn` | pick any note (with a preview) and open it to read; nothing is added to it |
| `ns` | pick a rendered PDF and open it in zathura |
| `on` | open the latest daily-note PDF |
| `bs` | pick a book from Google Drive `Books/` |
| `notes status` | what changed since your last save |
| `notes save "message"` | **save a version and push it to GitHub** (message optional) |
| `notes sync` | get changes saved from another computer |
| `notes log daily/2026-11-19.md` | every saved version of one note, with what changed |
| `notes --help` | all of the above |

| In Neovim | Does |
|---|---|
| `Space n f` | find a note |
| `Space n g` | search text inside all notes |
| `Space n r` / `Space n p` | render this note to PDF / slides now |
| `Space n h` | this note's history: pick a version, see what changed |
| `Space n c` | save all notes to GitHub (asks for a message; `Esc` cancels) |
| `;t` (while typing) / `Space n t` | add a small time stamp: `## Standup;t` becomes `## Standup · *2026-11-20 08:55*`. Type `;t` quickly; if you're slower, put a space before and after it (`## Standup ;t `) and it expands when you type the space. `Space n t` adds one to the end of the current line |

Writing a note (`Ctrl+S`) also re-renders its PDF in the background, so the PDF is always current.

**When to save:** whenever you've finished something worth keeping, and before you stop for the day. Saving is by hand on purpose: you decide what a version is. Until you save, changes exist only on the M2.

## First-time setup

Do this once, in order.

1. **Create the repo:**
   ```sh
   notes init
   ```
   This makes `~/Notes` with `daily/`, `attachments/`, a `.gitignore` for PDFs, and the same secret scanner (gitleaks) your dotfiles use, which checks every save for passwords and keys.

2. **Create the private GitHub repo and save the first version:**
   ```sh
   gh repo create notes --private --source ~/Notes --remote origin
   notes save "Start notes repo"
   ```
   The first command creates `github.com/<you>/notes`, **private**, and connects `~/Notes` to it. The second records everything and pushes it. Check it on GitHub: the repo should show a lock icon.

**Old notes stay in Google Drive.** The notes from before November 2026 (`Notes/src/note-….md` and `Markdown/`) weren't moved: the new repo starts fresh. They're still there to read, and the Drive copy of a note can be brought over by hand at any time: copy the file into `~/Notes`, add front matter (the example above), then `notes save`.

## Editing from your Android phone

Your phone doesn't keep its own copy of the notes. It opens a terminal **on the M2** through Tailscale and runs Neovim there, the same as at your desk. So there's nothing to sync and nothing to conflict. The one condition is that **the M2 must be awake**.

> **SSH** (secure shell): a way to open a terminal on another computer over the network, encrypted. **Termux**: a terminal app for Android, which includes the `ssh` command. **SSH key**: a pair of files that proves who you are without a password; the private half stays on the phone.

**One-time setup:**

1. **On the M2: turn on Remote Login.** System Settings → General → Sharing → **Remote Login** on. Under "Allow access for", choose **Only these users** and keep just yourself.
2. **Find the M2's Tailscale address:** run `tailscale status` on the M2. The first line starts with its address (`100.x.y.z`) followed by its name. Use the **address**: Termux looks up names with its own public name servers, not Tailscale's, so the name fails there with "No address associated with hostname". A device's Tailscale address doesn't change. Also check that the phone's line doesn't say `offline`; if it does, switch on the Tailscale app on the phone.
3. **On the phone: install Termux.** The Termux project recommends installing it from F-Droid or its GitHub releases. Open it and run:
   ```sh
   pkg update && pkg install openssh
   ssh-keygen -t ed25519            # press Enter to accept the defaults
   ssh-copy-id <you>@<mac-address>     # asks your M2 login password once, then installs the key
   ```
4. **Connect:**
   ```sh
   ssh <you>@<mac-address>
   ```
   You're now in the M2's shell. Type `nt`, `omn` or `nvim`, and `exit` when you're done. To make it one word, run `echo 'alias mac="ssh <you>@<mac-address>"' >> ~/.bashrc` in Termux once. From then on, typing `mac` connects.
5. **Recommended: turn off password logins.** Remote Login also listens on your home Wi-Fi, so once the key works, allow keys only. On the M2:
   ```sh
   printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\n' | sudo tee /etc/ssh/sshd_config.d/100-keys-only.conf
   ```
   Then switch Remote Login off and on again to apply it. Test from Termux again before closing anything.

**Typing on the phone:** Termux shows an extra row of keys with `ESC`, `CTRL`, `TAB` and arrows, which is enough for Vim. (Caps Lock as Ctrl is Karabiner on the M2; on the phone, use that row.)

**Keeping the M2 reachable:** a sleeping laptop can't answer. Keep it plugged in and turn on System Settings → Battery → Options → **Prevent automatic sleeping on power adapter when the display is off**. With the lid closed, it stays awake while it's on power with an external display connected.

**If the phone is lost.** The phone holds a key that opens the M2, so protect it in advance and know how to cut it off:

- *In advance:*
  - a strong screen lock on the phone (Android encrypts the phone's storage once a lock is set);
  - a **passphrase on the SSH key**: `ssh-keygen -p -f ~/.ssh/id_ed25519` in Termux. Termux then asks for it each time you connect, and a stolen key file is useless without it;
  - Samsung's **Find My Mobile** (or Google's Find Hub) switched on, so you can lock or wipe the phone remotely.
- *When it's gone*, in this order:
  1. Remove the phone from your Tailscale network: [login.tailscale.com/admin/machines](https://login.tailscale.com/admin/machines) → the phone → **Remove**. From that moment it can't reach the M2 at all.
  2. Remove its key on the M2: open `~/.ssh/authorized_keys` and delete the line that ends with the phone's key name (Termux keys end in something like `u0_a123@localhost`).
  3. Lock or wipe the phone with Find My Mobile.

The phone holds no GitHub or notes credentials: saving happens on the M2. So those steps cut off everything.

**The Ubuntu spares** are on Tailscale too, so Termux can reach them the same way (with their own address and key). Their notes are separate copies, though; see the next section.

**Your agents too:** from the same SSH session, `rex ls` lists your Rex sessions and `rex capture` prints what a terminal shows. (On a spare, `herdr` attaches to its agents session.)

## Notes on an Ubuntu spare

The Mac Pro and Mac mini ([chapter 14](14-spare-linux.md)) have the `notes` command and the Neovim keys, but not the notes themselves. To write notes on one, get your copy once:

```sh
gh repo clone notes ~/Notes      # your private notes repo (gh must be signed in)
```

Then it's the same as on the M2, with one habit added, because now **two computers** hold copies: run `notes sync` when you sit down, and `notes save` before you stand up. Do the same on the M2 the next time you use it. Forgetting is how a conflict happens (below). Two things stay M2-only for now: rendering PDFs (pandoc uses `xelatex` and the Noto Serif KR font, which the spares don't have), and `bs`, which reads your books from Google Drive.

## When it breaks

- **`notes save` says the commit was refused by gitleaks:** the scanner found something that looks like a password or key. Remove it from the note and save again. Never skip the check with `--no-verify`.
- **`notes save` says "saved locally (no GitHub remote yet)":** step 2 of the first-time setup hasn't been done. The version is safe on the M2; it goes to GitHub with your next save after the repo exists.
- **`notes sync` stops with a conflict:** the same lines changed on two computers. Open the file, keep the right text, delete the `<<<<<<<`, `=======`, `>>>>>>>` lines, then run `git -C ~/Notes add -A && git -C ~/Notes rebase --continue`. (If you only edit on the M2, from the desk or over SSH, this can't happen.)
- **A PDF doesn't update:** `Space n r` renders it by hand and shows the error if pandoc fails. A common cause is a character the PDF font can't draw (it covers English and Korean).
- **zathura says "Found no plugins" or "Could not determine file type"** (`on`, `ns`, `bs`): a Homebrew upgrade of zathura lost the link to its PDF plugin. Run `zathura-link-plugins`. The brew bundle script and `updater` (homebrew) already do this after every change, so it should only happen after a plain `brew upgrade`.
- **`ssh` from the phone says "No address associated with hostname":** you used the M2's name; use its `100.x.y.z` address (see step 2 above).
- **`ssh` from the phone says "connection refused" or times out:** the M2 is asleep, Remote Login is off, or Tailscale isn't connected on one side.
- **"Permission denied (publickey)" from the phone:** the key isn't installed on the M2; rerun `ssh-copy-id` (it needs password logins on for that one run, so undo step 5 temporarily if you already did it).

## Later: the website

Nothing here needs the website, and it doesn't need to be decided now. When you build it (Astro + Svelte on Cloudflare), it will:

- read this repo when it builds, and publish only notes with `public: true`;
- show private notes under `/private/…`, behind **Cloudflare Access**, which asks for your Google sign-in;
- serve big attachments from **R2**, and use **D1** for extras like search or view counts;
- load a Korean web font in small pieces, so pages stay fast.

Your notes are ready for it as they are: markdown with front matter, standard links, small images next to the notes.

Next: [Drive backup →](13-drive-backup.md)

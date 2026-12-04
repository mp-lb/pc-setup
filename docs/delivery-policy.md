# Delivery policy: Eager

If you are working on the base checkout on the main branch, commit changes eagerly and immediately push to the remote main branch. The goal is to keep local main and remote main from drifting.

If you are working on a worktree, you should have a branch already. Keep the local branch in sync with a remote copy in the same way. Don't touch main locally or remotely.

Make it clear every time you push by saying "**All changes synced with the remote `main` branch.**".

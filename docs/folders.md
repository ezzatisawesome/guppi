# Folders

A folder keeps related dashboards, data views, docs, tests and their runs
together, so anyone can find them.

![The Folders panel beside an open doc: the Rail board folder holds a subfolder, the rail_bringup test with its runs, a data view, two docs and a PCB](images/folders-panel.png)

## Make one

1. Click the Guppi logo (top left) to open **Pages**.
2. Click **New** ▸ **Folder** and name it.
3. Drag dashboards, data views, docs and tests into it from the Folders panel.

To make something new inside a folder, right-click the folder and choose
**New dashboard**, **New data view**, **New doc**, **New PCB** or **New folder**.

## Find things

- **Pages** has two views: **Folders** groups your work, **Recent** lists it
  newest first. The search box covers both.
- The Folders panel sits at the left of every page. Pages in no folder are
  under Unfiled.
- A test in a folder lists its runs; click one to open it.

## Rename, delete, undo

Right-click anything in the Folders panel:

- **Rename** (or F2, or double-click). **Change icon…** gives a folder an emoji.
- **Duplicate into this folder** copies a dashboard or data view.
- **Remove from folder** sends it back to Unfiled.
- Deleting a page happens at once; click **Undo** on the message that appears.
  ⌘Z in the Folders panel undoes a move or rename.
- **Move to Trash** on a subfolder keeps it 30 days. **Trash** shows at the
  bottom of the Folders panel; right-click an item there and choose **Restore**.
- **Delete folder…** on a top-level folder asks you to type its name. Its
  pages and tests go back to Unfiled; its subfolders go for good.

## Split view and panels

- Drag a page by its name onto the edge of the open page to see both side by
  side; drop it in the middle to swap them. Double-click a page's name to fill
  the window, again to go back.
- Right-click an empty spot on a page to show or hide the Folders, Runs,
  Channels and Sequence logs panels. ⌘B shows or hides Folders (except while
  you're typing in a doc, where it's bold).

From the terminal: [`guppi folders` and `guppi tests`](cli.md#sort-tests-and-pages-into-folders).

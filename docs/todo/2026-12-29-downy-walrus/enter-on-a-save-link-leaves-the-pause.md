# Enter on a save link leaves the pause

**What is seen:** in the pause, after a click on "Save the log" or "Save the figures", the link has the keyboard. Enter then saves the file once more and ends the pause too, since the game hears the same key. A release's page has no such links.

**Where:** the page and what it hears, in the crate `shell`. Found by the review of pull request #3097, which shows the links on the title and in the pause alone; the fault is older than it.

**Done when** a key that presses a link does nothing in the game.

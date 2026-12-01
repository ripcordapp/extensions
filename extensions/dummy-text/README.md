# Lorem Ipsum JP

Generate Dummy Text as a Ripcord extension: type a number of characters, choose Japanese or
English, and Return pastes filler text of exactly that length into the app you were in. It's built
as Ripcord's built-in builds it, after Raycast's Japanese Lorem Ipsum Generator. Left empty, the
field means 1 character and the language Japanese.

A `run` command answering `{"paste": "…"}`, which needs a Ripcord that pastes such an answer;
an older one does nothing with it. Written in JavaScript for Automation (`osascript`), which every
Mac has, so it needs nothing installed.

Install it from Ripcord's Store. To work on it, link this folder in instead, so Ripcord reads
your copy as you edit it:

```sh
ln -s "$PWD" ~/.config/ripcord/extensions/dummy-text
```

Its word lists and icon are from Raycast's Japanese Lorem Ipsum Generator, by seita1996, under the
MIT License in [LICENSE-lipsum.txt](LICENSE-lipsum.txt).

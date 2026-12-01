# HTTP Status Codes

HTTP Status Codes as a Ripcord extension, listed as Raycast's lists them: each code under its
class (1xx Informational to 5xx Server Error), with a dot in the class's color, the code and its
name. Type a number, a name or what a code means to find it. Return opens its page on MDN,
⌘Return copies the code, and ⌘K has Copy Name.

The dots need a Ripcord that draws an item's `"icon": {"dot": …}`; an older one shows the
extension's icon on every row.

Written in sh and awk, with the codes in the script itself, so it needs nothing installed and
nothing from the network.

Install it from Ripcord's Store. To work on it, link this folder in instead, so Ripcord reads
your copy as you edit it:

```sh
ln -s "$PWD" ~/.config/ripcord/extensions/http-status-codes
```

Its icon is Raycast's HTTP Status Codes extension's, by Alex_; see
[LICENSE-icon.txt](LICENSE-icon.txt).

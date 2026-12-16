-- Eager terminal plugins
require("terminal.plugins.snacks")
require("terminal.plugins.mini")
require("terminal.plugins.blink")

-- Lazy-loaded terminal plugins via lz.n
require("lz.n").load(require("terminal.plugins.lazy"))

-- Eager terminal plugins
require("terminal.plugins.snacks")
require("terminal.plugins.mini")

-- Lazy-loaded terminal plugins via lz.n
require("lz.n").load(require("terminal.plugins.lazy"))

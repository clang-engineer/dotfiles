require("git"):setup()
require("bookmarks"):setup({ persist = "all" })
require("duckdb"):setup()
require("mime-ext.local"):setup({ fallback_file1 = true })

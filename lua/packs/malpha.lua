vim.pack.add({
	{
		src = "https://github.com/tkachenkosi/malpha.nvim.git",
		name = "malpha.nvim",
		version = "master",
	},
})

require("malpha").setup({
	count_recent = 25,
	add_filter = true,
	update_pinned_mode = true,
	pinned = {
		{"4", "/home/sa/.config/nvim/.helpkeys.md"},
	-- 	{"4", "/home/sa/.config/alacritty/alacritty.toml"},
	-- 	{"5", "/home/sa/.config/markpath/markpath.txt"},
	}
})


require("malpha").enable_autostart()

NVIM ?= nvim
STYLUA ?= stylua
LUA_LS ?= lua-language-server
VIMRUNTIME ?= $(shell $(NVIM) --headless -u NONE -i NONE -n -c "lua io.write(vim.env.VIMRUNTIME or (vim.fn.fnamemodify(vim.v.progpath, ':h:h') .. '/share/nvim/runtime'))" -c qa 2>/dev/null)

.PHONY: format format-check typecheck

typecheck:
	VIMRUNTIME="$(VIMRUNTIME)" $(LUA_LS) --check . --configpath=scripts/luarc.json --checklevel=Warning

format:
	$(STYLUA) lua/

format-check:
	$(STYLUA) --check lua/

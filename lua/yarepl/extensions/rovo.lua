local yarepl = require 'yarepl'
local util = require 'yarepl.extensions.utility'

local M = {}

---@class yarepl.extensions.RovoConfig
---@field rovo_cmd string|string[]
---@field rovo_args string[]
---@type yarepl.extensions.RovoConfig
M.config = {
    rovo_cmd = 'rovo',
    rovo_args = {},
}

function M.setup(params)
    M.config = vim.tbl_deep_extend('force', M.config, params or {})
end

function M.create_rovo_meta()
    return {
        cmd = function()
            return util.build_cmd('rovo', M.config.rovo_cmd, M.config.rovo_args)
        end,
        formatter = 'bracketed_pasting_delayed_cr',
        send_delayed_final_cr = true,
    }
end

yarepl.commands.rovo = function(opts)
    local subcmd = table.remove(opts.fargs, 1)
    if subcmd == 'set_args' then
        M.config.rovo_args = opts.fargs
    elseif subcmd == 'exec' then
        if #opts.fargs == 0 then
            vim.notify('Yarepl rovo exec: prompt or slash command required', vim.log.levels.ERROR)
            return
        end
        util.send_to_repl_raw('rovo', opts.count, table.concat(opts.fargs, ' '), true)
    elseif subcmd then
        vim.notify('Yarepl rovo: unknown subcommand: ' .. subcmd, vim.log.levels.ERROR)
    else
        vim.notify('Yarepl rovo: subcommand required', vim.log.levels.ERROR)
    end
end

yarepl.completions.rovo = {
    set_args = function()
        return { '--restore' }
    end,
    exec = function()
        return { '/sessions', '/exit' }
    end,
}

vim.api.nvim_set_keymap('n', '<Plug>(yarepl-rovo-exec)', '', {
    noremap = true,
    callback = function()
        return util.partial_cmd_with_count_expr 'Yarepl rovo exec '
    end,
    expr = true,
})

return M

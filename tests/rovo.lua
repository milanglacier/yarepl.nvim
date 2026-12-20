vim.opt.runtimepath:prepend(vim.fn.getcwd())

local yarepl = require 'yarepl'
assert(yarepl.commands.rovo == nil)

local rovo = require 'yarepl.extensions.rovo'
local meta = rovo.create_rovo_meta()
assert(vim.deep_equal(meta.cmd(), { 'rovo' }))
assert(meta.formatter == 'bracketed_pasting_delayed_cr' and meta.send_delayed_final_cr)

rovo.setup { rovo_cmd = { '/path with spaces/rovo' } }
yarepl.setup { metas = { rovo = meta } }
vim.cmd 'Yarepl rovo set_args --restore'
assert(vim.deep_equal(meta.cmd(), { '/path with spaces/rovo', '--restore' }))
vim.cmd 'Yarepl rovo set_args'
assert(vim.deep_equal(meta.cmd(), { '/path with spaces/rovo' }))

local function complete(line)
    return vim.fn.getcompletion('Yarepl rovo ' .. line, 'cmdline')
end

assert(vim.deep_equal(complete 'set_args --r', { '--restore' }))
assert(vim.deep_equal(complete 'exec /s', { '/sessions' }))
assert(vim.deep_equal(complete 'exec /e', { '/exit' }))
assert(vim.fn.maparg('<Plug>(yarepl-rovo-exec)', 'n') ~= '')

-- Capture calls in this headless process without launching an agent.
local function capture(target, key)
    local calls = {}
    target[key] = function(...)
        table.insert(calls, { ... })
    end
    return calls
end

local sent = capture(vim.fn, 'chansend')
local errors = capture(vim, 'notify')
vim.cmd 'Yarepl rovo'
vim.cmd 'Yarepl rovo unknown'
vim.cmd 'Yarepl rovo exec'
assert(#errors == 3 and #sent == 0)
for _, err in ipairs(errors) do
    assert(err[2] == vim.log.levels.ERROR)
end

local function repl(name, channel)
    return { name = name, term = channel, bufnr = vim.api.nvim_create_buf(false, true) }
end

-- Keep the real named REPL routing, including the delayed submit.
yarepl._repls = { repl('bash', 11) }
vim.cmd '1Yarepl attach_buffer'
vim.cmd 'Yarepl rovo exec no matching session'
assert(#errors == 4 and #sent == 0)

local function check_send(command, channel, text)
    local before = #sent
    vim.cmd(command)
    assert(vim.deep_equal(sent[before + 1], { channel, { text } }))
    assert(vim.wait(2000, function()
        return #sent == before + 2
    end))
    assert(vim.deep_equal(sent[before + 2], { channel, '\r' }))
end

yarepl._repls[2] = repl('rovo', 22)
yarepl._repls[3] = repl('rovo', 33)
check_send('Yarepl rovo exec /sessions', 22, '/sessions')
vim.cmd '3Yarepl attach_buffer'
check_send('Yarepl rovo exec explain this function', 33, 'explain this function')
check_send('2Yarepl rovo exec /exit', 22, '/exit')

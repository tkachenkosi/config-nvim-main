local M = {}

local config = {
    idle_time        = 15000, -- миллисекунды (15 секунд)
    enabled          = true,
    ignore_filetypes = {},
    ignore_buftypes  = { 'prompt', 'nofile' },
    notify_on_stop   = false,
    on_before_stop   = nil,
}

local uv = vim.uv or vim.loop
local timer = nil
local augroup = nil

-- Кэшированный callback — не создаётся заново при каждом reset
local on_timeout = vim.schedule_wrap(function()
    local ft = vim.bo.filetype
    local bt = vim.bo.buftype
    if vim.tbl_contains(config.ignore_filetypes, ft) then return end
    if vim.tbl_contains(config.ignore_buftypes,  bt) then return end

    local mode = vim.api.nvim_get_mode().mode
    if mode:sub(1, 1) ~= 'i' then return end

    if config.on_before_stop then
        local ok, proceed = pcall(config.on_before_stop)
        if ok and proceed == false then return end
    end

    pcall(vim.cmd, 'stopinsert')

    if config.notify_on_stop then
        vim.notify("Insert mode stopped by idle timeout.", vim.log.levels.WARN)
    end
end)

local function reset_timer()
    if not config.enabled then return end

    if timer then
        timer:stop()
    else
        timer = uv.new_timer()
    end
    timer:start(config.idle_time, 0, on_timeout)
end

local function stop_timer()
    if timer then
        timer:stop()
        timer:close()
        timer = nil
    end
end

local function should_skip()
    return vim.tbl_contains(config.ignore_filetypes, vim.bo.filetype)
        or vim.tbl_contains(config.ignore_buftypes,  vim.bo.buftype)
end

local function setup_autocmds()
    -- Очищаем старый таймер перед пересозданием
    stop_timer()

    augroup = vim.api.nvim_create_augroup('IdleStopInsert', { clear = true })

    vim.api.nvim_create_autocmd('InsertEnter', {
        group = augroup,
        callback = function()
            if not should_skip() then reset_timer() end
        end,
    })

    vim.api.nvim_create_autocmd({ 'TextChangedI', 'CursorMovedI' }, {
        group    = augroup,
        callback = reset_timer,
    })

    vim.api.nvim_create_autocmd('InsertLeave', {
        group    = augroup,
        callback = stop_timer,
    })
end

function M.enable()
    config.enabled = true
    if vim.api.nvim_get_mode().mode:sub(1, 1) == 'i' then reset_timer() end
end

function M.disable()
    config.enabled = false
    stop_timer()
end

function M.toggle()
    if config.enabled then M.disable() else M.enable() end
    vim.notify('IdleStopInsert: ' .. (config.enabled and 'enabled' or 'disabled'),
               vim.log.levels.INFO)
end

function M.is_enabled()
    return config.enabled
end

function M.setup(user_config)
    config = vim.tbl_deep_extend('force', config, user_config or {})

    assert(type(config.idle_time) == 'number' and config.idle_time > 0,
           '[stop-ins] idle_time must be a positive number (milliseconds)')

    setup_autocmds()

    vim.api.nvim_create_user_command('IdleStopInsertToggle',  function() M.toggle()  end, {})
    vim.api.nvim_create_user_command('IdleStopInsertEnable',  function() M.enable()  end, {})
    vim.api.nvim_create_user_command('IdleStopInsertDisable', function() M.disable() end, {})
end

return M

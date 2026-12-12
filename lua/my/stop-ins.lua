local M = {}
-- Автозавершение режима вставки при бездействии.

-- Настройки по умолчанию
local config = {
  idle_time = 150,	-- время бездействия в секундах
  enabled = true,
	ignore_buftypes  = { 'prompt', 'nofile' },
}

-- Внутреннее состояние
local timer = nil
local augroup = nil
local is_enabled = true

-- Функция сброса таймера
local function reset_timer()
  -- Если плагин выключен, ничего не делаем
  if not is_enabled then
    return
  end

  -- Инициализируем таймер при первом вызове
  if not timer then
    timer = vim.uv.new_timer()
  end

  -- Останавливаем предыдущий таймер и запускаем новый
  timer:stop()
  timer:start(config.idle_time * 1000, 0, vim.schedule_wrap(function()
    -- Проверяем, что мы всё ещё в режиме вставки, прежде чем выходить
    local mode = vim.api.nvim_get_mode().mode
    if mode:sub(1, 1) == 'i' then
      pcall(vim.cmd('stopinsert'))
    end
  end))
end

-- Функция остановки таймера (например, при выходе из Insert mode)
local function stop_timer()
  if timer then
    timer:stop()
		timer:close()
    timer = nil
		vim.notify("Insert mode has been stopped.", vim.log.levels.WARN)
  end
end

-- Настройка автокоманд
local function setup_autocmds()
  augroup = vim.api.nvim_create_augroup('IdleStopInsert', { clear = true })

  -- Запускаем таймер при входе в режим вставки
  vim.api.nvim_create_autocmd('InsertEnter', {
    group = augroup,
    callback = function()
      reset_timer()
    end,
  })

  -- Сбрасываем таймер при любом изменении текста или движении курсора в Insert mode
  vim.api.nvim_create_autocmd({ 'TextChangedI', 'CursorMovedI' }, {
    group = augroup,
    callback = function()
      reset_timer()
    end,
  })

  -- Останавливаем таймер при выходе из режима вставки
  vim.api.nvim_create_autocmd('InsertLeave', {
    group = augroup,
    callback = function()
      stop_timer()
    end,
  })
end

-- Публичные функции для управления плагином
function M.enable()
  is_enabled = true
  -- Если мы уже в Insert mode, запускаем таймер
  if vim.api.nvim_get_mode().mode:sub(1, 1) == 'i' then
    reset_timer()
  end
end

function M.disable()
  is_enabled = false
  stop_timer()
end

function M.toggle()
  if is_enabled then
    M.disable()
  else
    M.enable()
  end
end

-- Функция настройки плагина
function M.setup(user_config)
  -- Объединяем пользовательские настройки с настройками по умолчанию
  config = vim.tbl_deep_extend('force', config, user_config or {})

  -- Инициализируем состояние
  is_enabled = config.enabled

  -- Настраиваем автокоманды
  setup_autocmds()

  -- Создаём пользовательскую команду для удобства (необязательно)
  vim.api.nvim_create_user_command('IdleStopInsertToggle', function()
    M.toggle()
    vim.notify('IdleStopInsert: ' .. (is_enabled and 'enabled' or 'disabled'), vim.log.levels.INFO)
  end, {})
end

return M

return {
  "ui2",
  virtual = true,
  -- noice replaces the message/cmdline UI, so the two cannot be used together
  enabled = not vim.g.noice,
  event = "DeferredUIEnter",
  after = function()
    require("vim._core.ui2").enable({
      enable = true, -- Whether to enable or disable the UI.
      msg = { -- Options related to the message module.
        ---@type 'cmd'|'msg' Default message target, either in the cmdline or in a separate ephemeral message window.
        ---@type string|table<string, 'cmd'|'msg'|'pager'> Default message target or table mapping |ui-messages| kinds and triggers to a target.
        -- NOTE: a string value becomes the default target, which must be 'cmd' or 'msg';
        -- 'pager' is only valid per kind/trigger (a string "pager" crashes msg_clear()).
        targets = "cmd",
        -- NOTE: 'timeout' (msg window) and 'maxheight' (expanded cmdline) moved to the
        -- 'messagesopt' option; defaults are 4000 ms / 50% of 'lines'.
        dialog = { -- Options related to dialog window.
          height = 0.5, -- Maximum height.
        },
        msg = { -- Options related to msg window.
          height = 0.5, -- Maximum height.
        },
        pager = { -- Options related to message window.
          height = 1, -- Maximum height.
        },
      },
    })
  end,
}

local M = {}

-- tell the desktop pet (~/repositories/desktop-pet) how a submission went: a custom event on
-- hyprland's socket2, ignored when she is away; no hyprctl (mac) - nothing to do
function M.judged(accepted)
	if vim.fn.executable("hyprctl") == 1 then
		local event = accepted and "code-accepted" or "code-rejected"
		vim.system({ "hyprctl", "-q", "dispatch", ('hl.dsp.event("%s")'):format(event) })
	end
end

return M

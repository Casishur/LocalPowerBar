for _,name in ipairs({"blitz","battery"}) do
  data:extend{{
    type="sprite",
    name="lpb-"..name,
    filename="__LocalPowerBar__/icons/"..name..".png",
    width=22, height=22,
    flags={"gui-icon"}
  }}
end

-- @noindex

-- [ReaStack] the seed is a whole number from 1 to 99999 that can be seen, typed and kept: the same stack with the same
-- seed gives the same result. Kept in settings.json (the last seed used) and with saved stacks. (Was the clock at start-up.)
SEED_MAX = 99999
local function new_seed_number()
  return math.floor(reaper.time_precise() * 1000003) % SEED_MAX + 1
end
local seed = (settings and tonumber(settings.seed)) or new_seed_number()
seed = math.max(1, math.min(SEED_MAX, math.floor(seed)))
if settings and save_settings and not settings.seed then settings.seed = seed; save_settings(settings) end -- kept from the first start on
function init_random()
    math.randomseed(seed)
    math.random()
    math.random()
    math.random()
end

function get_seed() return seed end

function set_seed(n)
  n = tonumber(n)
  if not n then return end
  seed = math.max(1, math.min(SEED_MAX, math.floor(n)))
  if settings and save_settings then
    settings.seed = seed
    save_settings(settings)
  end
  init_random()
end

function reset_seed() -- the Seed button: a new number
  local n = new_seed_number()
  if n == seed then n = n % SEED_MAX + 1 end
  set_seed(n)
end

function rand()
  return math.random()
end

function get_random_num(arg)
  local vals = arg:sub(2)
  local s,e = table.unpack(str_split(vals, '='))
  s = tonumber(s)
  e = tonumber(e)

  local val = rand()*(e-s) + s
  return val
end

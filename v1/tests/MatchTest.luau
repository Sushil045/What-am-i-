return function()
local M=require(game.ServerScriptService.Server.TableMatch)
local a,b,c={UserId=1,DisplayName="A"},{UserId=2,DisplayName="B"},{UserId=3,DisplayName="C"}
local function nop() end
local m=M.new(1,nop,nop,nop)
m:join(a) m:join(b) assert(m.phase=="Countdown") m:leave(b) assert(m.phase=="Waiting")
m:join(b) m:join(c) m:nextRound()
for _,bad in {0,5,2.5,"A"} do m:pick(a,bad) assert(not m.picks[1]) end
m:pick(a,m.correct) m:pick(a,m.correct%4+1)
local s=m:state()
assert(s.players[1].locked and not s.reveal and not s.correct and not s.picks and m.picks[1]==m.correct)
m:pick(b,m.correct%4+1) m:leave(c) assert(m.phase=="Reveal" and m.ps[2].strikes==1)
m:nextRound() m:pick(a,m.correct) m:show() assert(m.ps[2].strikes==2)
m:nextRound() m:pick(a,m.correct) m:pick(b,m.correct%4+1) assert(m.ps[2].out)
m:nextRound() assert(m.phase=="MatchOver") m:leave(a) m:leave(b) assert(m.phase=="Waiting")
print("MatchTest passed")
end

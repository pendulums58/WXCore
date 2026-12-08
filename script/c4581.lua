-- WXDi-CP02-034 一之瀬アスナ(バニーガール)
-- 【出】：対戦相手の手札を２枚見ないで選び、捨てさせる。
-- 【出】《無》：ターン終了時まで、対戦相手のすべてのシグニのパワーを－3000する。
-- 【絆出】手札から＜ブルアカ＞のカードを１枚捨てる：カードを２枚引く。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil)
    local n=math.min(2,g:GetCount())
    if n>0 then Duel.SendToTrash(Duel.SelectCards(tp,g,n,n),REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{C}")
  e2:SetOperation(function(e,tp)
    -- [まで] ターン終了時まで(FAQ 1: 발동 시 장에 있던 시그니만)
    for tc in Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,nil):Iter() do
      aux.AddPower(e,tc,-3000)
    end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetCondition(aux.BondCon())
  e3:SetCost(aux.DiscardCost(1,ba))
  e3:SetOperation(function(e,tp) Duel.Draw(tp,2) end)
  c:RegisterEffect(e3)
end

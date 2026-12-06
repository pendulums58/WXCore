-- WXDi-P14-006 炎泳華　遊月・燦
-- 【出】ライフクロス１枚をクラッシュする：対戦相手のライフクロス１枚をトラッシュに置く。
-- 【起】《ターン１回》《赤》《無》：あなたのライフクロスが２枚以下の場合、あなたの赤のシグニ１体を対象とし、ターン終了時まで、それは【アサシン】を得る。
-- 【起】エクシード４：フェゾーネマジックのクラフトから２種類を１枚ずつ公開しルリグデッキに加える。（フェゾーネマジックは５種類ある）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.GetLifetopGroup(tp,1):GetCount()>0 end
    Duel.Crush(tp,1)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetLifetopGroup(1-tp,1)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{R}{C}")
  e2:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()>2 then return end
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_RED) end,tp,LOCATION_SZONE,0,1,1,nil):GetFirst()
    if tc then aux.GrantKeyword(e,tc,EFFECT_ASSASSIN) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)

  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_IGNITION)
  e9:SetDescription(aux.Ability(id,2))
  e9:SetRange(LOCATION_LRIG)
  e9:SetExceedCost(4)
  -- 같은 종류 2장은 안 된다(FAQ 1). 공개하고 루리그 덱에
  e9:SetOperation(function(e,tp)
    local m=Duel.SelectModes(tp,2,2,aux.STR.FEZONE_WHITE,aux.STR.FEZONE_RED,aux.STR.FEZONE_BLUE,aux.STR.FEZONE_GREEN,aux.STR.FEZONE_BLACK)
    local g=Group.CreateGroup()
    for _,i in ipairs(m) do
      local x=Duel.AddCraft(({5859,5860,5861,5862,5863})[i+1],tp)
      if x then g:AddCard(x) end
    end
    if g:GetCount()>0 then Duel.ConfirmCards(1-tp,g) end
  end)
  c:RegisterEffect(e9)
end

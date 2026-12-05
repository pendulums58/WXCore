-- WXDi-P11-004 WISH IN… (ピース)
-- このゲームの間、あなたは以下の能力を得る。
-- 『【自】：あなたのメインフェイズ開始時、あなたの手札が５枚以下の場合、カードを１枚引く。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    -- [の間] 「このゲームの間」 플레이어가 얻는 【自】
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,0))
    g:SetCode(EVENT_PHASE_START+PHASE_MAIN)
    g:SetCondition(function(e2,p) return Duel.GetTurnPlayer()==p end)
    g:SetOperation(function(e2,p)
      if Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()<=5 then Duel.Draw(p,1) end
    end)
    Duel.RegisterEffect(g,tp)
  end)
  c:RegisterEffect(e1)
end

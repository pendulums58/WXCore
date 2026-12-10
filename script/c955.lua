-- SPDi43-32 翠魔姫 Bグレートソード
-- 【自】：あなたのアタックフェイズ開始時、対戦相手はカードを１枚引くか【エナチャージ１】をしてもよい。
-- 【起】《緑》：あなたの場に《340　バン》がいる場合、ターン終了時まで、このシグニは【Ｓランサー】を得る。
local s,id=GetID()
local BAN=950  -- 《340　バン》 = 《サイゴニタツ バン》(같은 팩, 《335　アキノ》와 같은 표기. SPDi43-28 FAQ 1)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local o=1-tp
    if not Duel.SelectYesNo(o) then return end
    if Duel.SelectOption(o,aux.STR.DRAW1,aux.STR.ENA_CHARGE1)==0 then Duel.Draw(o,1) else Duel.EnaCharge(o,1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetEnaCost("{G}")
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SIGNI) and Duel.GetMatchingGroup(function(x) return x:IsCardName(BAN) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 then
      aux.GrantKeyword(e,h,EFFECT_S_LANCER)  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e2)
end

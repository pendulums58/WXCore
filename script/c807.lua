-- WX24-P4-044 幻怪姫　ギュウキ
-- 【常】《相手ターン》：【シャドウ（あなたのルリグトラッシュにあるアーツが持つ色）】
-- 【常】《相手ターン》：あなたのシグニのパワーをあなたのルリグトラッシュにあるアーツ１枚につき＋1000する。
-- 【自】：あなたのターン終了時、あなたのトラッシュから《ガードアイコン》を持つシグニ１枚を対象とし、《無》《無》を支払ってもよい。そうした場合、それを手札に加える。
local s,id=GetID()
local COLORS={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
local function arts(tp) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil) end
function s.initial_effect(c)
  -- [の間] 【常】 무색은 색이 아니다(FAQ 1). 컷인한 아츠가 루리그 트래시에 가면 그 색도(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  e1:SetValue(function(e,x)
    for a in arts(e:GetHandlerPlayer()):Iter() do
      for _,k in ipairs(COLORS) do if a:IsColor(k) and x:IsColor(k) then return true end end
    end
    return false
  end)
  c:RegisterEffect(e1)
  -- [の間] 【常】
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_UPDATE_POWER)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetTargetRange(LOCATION_SIGNI,0)
  e2:SetTarget(function(e,x) return x:IsSigni() end)
  e2:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  e2:SetValue(function(e) return 1000*arts(e:GetHandlerPlayer()):GetCount() end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_TURN_END)
  e3:SetRange(LOCATION_SIGNI)
  e3:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and Duel.CanPayEna(tp,"{C}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}{C}") then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e3)
end

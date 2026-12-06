-- WXDi-P16-002 D-(A)LIVE!!
-- 【使用条件】【チーム】＜夢限少女＞＆全員レベル１以上
-- 次の対戦相手のターンの間、あなたは対戦相手のルリグによってダメージを受けず、グロウフェイズ以外であなたのデッキと手札とエナゾーンにあるカードは対戦相手の効果によってトラッシュに移動しない。
-- 次の対戦相手のターン終了時、カードを１枚引き【エナチャージ１】をする。
-- あなたのセンタールリグがレベル２以上の場合、次のあなたのエナフェイズ終了時まで、あなたのセンタールリグのリミットを＋２する。
local s,id=GetID()
function s.initial_effect(c)
  -- 「次の対戦相手のターンの間」은 같은 문장 전체(FAQ 1). 손패 버리기도 트래시로 가는 이동이라 막는다, 효과로 내는 에나 코스트는 막지 않는다(FAQ 3·4)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp)
    if not Duel.IsTeam(tp,"夢限少女") then return false end
    return Duel.GetMatchingGroup(function(x) return x:GetLevel()<1 end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()==0
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local nxt=Duel.GetTurnCount()+1
    local function opp_turn() return Duel.GetTurnCount()==nxt end
    -- [の間] 次の対戦相手のターンの間
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_DAMAGE)
    e1:SetTargetRange(1,0)
    e1:SetValue(aux.DAMAGE.OPP_LRIG)
    e1:SetCondition(opp_turn)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e1,tp)
    local e2=Effect.CreateEffect(h)
    e2:SetType(EFFECT_TYPE_FIELD)
    e2:SetCode(EFFECT_NO_MOVE)
    e2:SetTargetRange(LOCATION_MDECK+LOCATION_HAND+LOCATION_ENA,0)
    e2:SetCondition(function() return opp_turn() and Duel.GetPhase()~=PHASE_GROW end)
    e2:SetValue(function(e3,x,to_loc,reason,rp) return to_loc&LOCATION_TRASH~=0 and reason&REASON_EFFECT~=0 and rp==1-tp end)
    e2:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e2,tp)
    local e3=Effect.CreateEffect(h)
    e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e3:SetCode(EVENT_TURN_END)
    e3:SetCountLimit(1)
    e3:SetCondition(opp_turn)
    e3:SetOperation(function(e4,tp2)
      Duel.Draw(tp,1)
      Duel.EnaCharge(tp,1)
    end)
    e3:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e3,tp)
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    if lc and lc:GetLevel()>=2 then
      -- [まで] 次のあなたのエナフェイズ終了時まで(그 센터 루리그에)
      local mine=nxt+1
      local e4=Effect.CreateEffect(h)
      e4:SetType(EFFECT_TYPE_SINGLE)
      e4:SetCode(EFFECT_UPDATE_LIMIT)
      e4:SetValue(2)
      e4:SetCondition(function()
        local t=Duel.GetTurnCount()
        return t<mine or (t==mine and Duel.GetPhase()<=PHASE_ENA)
      end)
      e4:SetReset(RESET_PHASE+PHASE_END,3)
      lc:GrantEffect(e4)
    end
  end)
  c:RegisterEffect(e1)
end

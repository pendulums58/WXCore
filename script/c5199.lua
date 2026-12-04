-- WXDi-P05-006 永遠♡不滅　きゅるきゅる～ん☆ (ピース)
-- 【使用条件】【チーム】＜きゅるきゅるーん☆＞
-- このピースは、対戦相手が【使用条件】【チーム】を持つピースを使用する際、カットインして使用できる。
-- 以下の２つから１つを選ぶ。
-- ①【使用条件】【チーム】を持つ対戦相手のピース１枚を対象とし、それの効果を打ち消す。この方法で打ち消されたピースはゲームから除外される。
-- ②カードを１枚引き【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTiming(TIMING_MAIN+TIMING_ATTACK+TIMING_CUTIN)
  e1:SetCondition(function(e,tp) return Duel.IsTeam(tp,"きゅるきゅるーん☆") end)
  -- 근사: 피스에 컷인하는 창이 코어에 없어 ①은 지금 처리 중인 상대 【チーム】 피스가 있을 때만 무언가 한다
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==1 then
      Duel.Draw(tp,1)
      Duel.EnaCharge(tp,1)
      return
    end
    local x=Duel.GetCutinSpell()
    if x and x:GetControler()~=tp and x:IsType(TYPE_PIECE) and Duel.NegateSpell() then Duel.Exclude(x) end
  end)
  c:RegisterEffect(e1)
end

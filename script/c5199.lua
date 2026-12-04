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
  e1:SetTiming(TIMING_MAIN+TIMING_ATTACK)
  -- 상대가 【チーム】 피스를 쓸 때만 컷인. 컷인해서 ②를 골라도 된다(FAQ 2). 무효가 된 피스는 게임에서 제외(FAQ 1)
  e1:SetCondition(function(e,tp)
    if not Duel.IsTeam(tp,"きゅるきゅるーん☆") then return false end
    local x=Duel.GetCutinSpell(tp)
    return not x or (x:IsType(TYPE_PIECE) and aux.TEAM_PIECES[x:GetOriginalCode()])
  end)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==1 then
      Duel.Draw(tp,1)
      Duel.EnaCharge(tp,1)
      return
    end
    local x=Duel.GetCutinSpell(tp)
    if x and x:IsType(TYPE_PIECE) and aux.TEAM_PIECES[x:GetOriginalCode()] and Duel.NegateSpell() then Duel.Exclude(x) end
  end)
  c:RegisterEffect(e1)
  -- 「対戦相手が【使用条件】【チーム】を持つピースを使用する際、カットインして使用できる」
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetCode(EFFECT_ADD_TIMING)
  e2:SetRange(LOCATION_LDECK)
  e2:SetValue(TIMING_PIECE_CUTIN)
  c:RegisterEffect(e2)
end

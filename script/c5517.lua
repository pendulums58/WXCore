-- WXDi-P10-002 アフタヌーンティーショー (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- このゲームの間、あなたは以下の能力を得る。
-- 『【自】：あなたのアタックフェイズ開始時、以下の２つから１つを選ぶ。
-- ①あなたのエナゾーンからあなたのセンタールリグと共通する色を持つシグニ１枚を対象とし、それを手札に加える。
-- ②【エナチャージ１】』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  e1:SetOperation(function(e,tp)
    -- [の間] 「このゲームの間」 플레이어가 얻는 【自】. 여러 색 시그니는 하나라도 맞으면 된다(FAQ 1)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
    e1:SetCondition(function() return Duel.GetTurnPlayer()==tp end)
    e1:SetOperation(function()
      if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==1 then Duel.EnaCharge(tp,1) return end
      local col=aux.CenterColor(tp)
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetColor()&col~=0 end,tp,LOCATION_ENA,0,1,1,nil):GetFirst()
      if tc then Duel.SendToHand(tc) end
    end)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end

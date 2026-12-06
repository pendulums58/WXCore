-- WXDi-P14-001 スプラッシュフィールド
-- （【チーム】または【ドリームチーム】を持つピースはルリグデッキに合計１枚までしか入れられない）
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- 以下の２つから１つを選ぶ。
-- ①あなたのデッキの上からカードを５枚見る。その中からカードを２枚まで手札に加え、残りを好きな順番でデッキの一番下に置く。【シグニバリア】１つを得る。
-- ②対戦相手のシグニ１体を対象とし、それをトラッシュに置く。【ルリグバリア】１つを得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  -- ②는 대상이 없어도 【ルリグバリア】를 얻는다(FAQ 7)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local _,rest=aux.ExcavateToHand(tp,5,nil,0,2,true)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
      Duel.GainBarrier(tp,0,1)
    else
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then Duel.SendToTrash(tc,REASON_EFFECT) end
      Duel.GainBarrier(tp,1,1)
    end
  end)
  c:RegisterEffect(e1)
end

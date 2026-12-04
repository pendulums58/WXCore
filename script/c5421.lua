-- WXDi-P08-025 タマ・ばうんだり
-- 【出】：数字１つを宣言する。その後、あなたのデッキの上からカードを３枚公開する。その中に宣言した数字と同じレベルのシグニがある場合、対戦相手のシグニ１体を対象とし、それを手札に戻す。この効果で公開したカードを好きな順番でデッキの一番上に戻す。
local s,id=GetID()
function s.initial_effect(c)
  -- 덱에 없는 레벨도 선언할 수 있다(FAQ 1). 상대 시그니가 없어도 공개한다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local n=Duel.AnnounceNumber(tp,0,5)
    local g=aux.RevealTop(tp,3)
    if g:Filter(function(x) return x:IsSigni() and x:GetLevel()==n end,nil):GetCount()>0 then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then Duel.SendToHand(tc) end
    end
    g=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if g:GetCount()>0 then aux.ToDeckTopInOrder(tp,g) end
  end)
  c:RegisterEffect(e1)
end

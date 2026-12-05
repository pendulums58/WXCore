-- WXDi-P11-001 FLY ME TO THE FUTURE (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- 以下の２つから１つを選ぶ。
-- ①直前のターンにあなたのライフクロスが２枚以上クラッシュされていた場合、対戦相手のシグニ１体を対象とし、それをバニッシュし、カードを２枚引く。
-- ②直前のターンにあなたのライフクロスが４枚以上クラッシュされていた場合、あなたのデッキをシャッフルし一番上のカードをライフクロスに加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  e1:SetDeclare(function(e,tp)
    e:SetLabel(Duel.SelectModes(tp,1,1,aux.Stringid(id,0),aux.Stringid(id,1))[1])
  end)
  -- 크러시된 장수만 본다. 그 뒤 라이프가 늘어도 상관없다(FAQ 1)
  e1:SetOperation(function(e,tp)
    local n=Duel.GetCrushedCount(tp,true)
    if e:GetLabel()==0 then
      if n<2 then return end
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then Duel.Banish(tc) end
      Duel.Draw(tp,2)
    elseif n>=4 then
      aux.ShuffleDeck(tp)
      local top=Duel.GetDecktopGroup(tp,1)
      if top:GetCount()>0 then Duel.SendToLife(top,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
end

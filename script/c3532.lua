-- WX24-P3-038 日常茶飯
-- 以下の２つから１つを選ぶ。
-- ①このターン、次にあなたがダメージを受ける場合、代わりにダメージを受けない。
-- ②あなたのライフクロスが０枚の場合、あなたのデッキをシャッフルし一番上のカードをライフクロスに加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      -- [の間] 「このターン、次に」 한 번. 【シグニバリア】와 겹치면 코어는 이쪽을 먼저(FAQ 1은 고를 수 있다)
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_FIELD)
      e1:SetCode(EFFECT_NO_DAMAGE)
      e1:SetProperty(EFFECT_FLAG_NEXT_USE)
      e1:SetTargetRange(1,0)
      e1:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e1,tp)
      return
    end
    if Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()>0 then return end
    aux.ShuffleDeck(tp)
    local g=Duel.GetDecktopGroup(tp,1)
    if g:GetCount()>0 then Duel.SendToLife(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end

-- WXDi-P02-006 END　OF　THE　TURN (ピース)
-- 以下の２つから１つを選ぶ。
-- ①コストの合計が３以下のスペル１つを対象とし、それの効果を打ち消す。
-- ②あなたのトラッシュから《ガードアイコン》を持たないシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- ①은 스펠 컷인일 때만(라이프 버스트에는 컷인할 수 없다, FAQ 2)
  e1:SetDeclare(function(e,tp)
    local sp=Duel.GetCutinSpell()
    local m=1
    if sp and sp:GetCostTotal()<=3 then m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1)) end
    e:SetLabel(m)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==1 then
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      Duel.NegateSpell()
      return
    end
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
end

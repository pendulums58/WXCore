-- WX24-P3-018 ちより　第三章
-- 【自】：あなたのメインフェイズ開始時、あなたの場にある、中身が＜トリック＞のシグニである【マジックボックス】を３枚まで表向きにしてシグニにする。あなたのデッキの上からカードを３枚見る。その中からカードを１枚まで【マジックボックス】としてあなたのシグニゾーンに設置し、残りを好きな順番でデッキの一番下に置く。
-- 【起】《ゲーム１回》ファンタジー《赤×0》：クラフトの《転生したらレベル１のママ勇者だったけど無双してみた》１つを場に出す。
local s,id=GetID()
function s.initial_effect(c)
  -- 뒷면에서 앞면이 된 것이라 【出】은 발동하지 않는다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_MAIN)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local boxes=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_TRICK) end,tp,LOCATION_MAGICBOX,0,nil)
    for x in Duel.SelectCards(tp,boxes,0,3):Iter() do Duel.OpenMagicBox(x) end
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local b=Duel.SelectCards(tp,g,0,1):GetFirst()
    if b then Duel.SetMagicBox(b,tp) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local x=Duel.AddCraft(3582,tp)
    if x then Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e2)
end

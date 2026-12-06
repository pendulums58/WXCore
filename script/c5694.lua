-- WXDi-P13-001 不穏☆FU☆ON！
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- カードを２枚引き、あなたの手札からシグニを３枚まで場に出す。その後、あなたの場に《ディソナアイコン》のシグニが３体ある場合、対戦相手のシグニ１体を対象とし、それをデッキの一番下に置き、対戦相手は手札を２枚捨てる。
local s,id=GetID()
-- 여러 장을 한꺼번에 낸다. 【ライズ】 시그니를 먼저 내서 같이 내는 시그니를 받침으로 쓰지 않는다(WXDi-P13-002 FAQ 3)
function s.put(g,tp)
  local list={}
  for x in g:Iter() do if x:HasKeyword(EFFECT_RISE) then table.insert(list,1,x) else list[#list+1]=x end end
  for _,x in ipairs(list) do Duel.PutOnField(x,tp) end
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  -- 낸 시그니의 【出】은 이 피스가 끝난 뒤(FAQ 1). 상대 시그니가 없어도 패는 버린다(FAQ 2)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    local hand=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_HAND,0,nil)
    if hand:GetCount()>0 then
      Duel.SetSelectCheck(function(g) return Duel.CanPutAll(g,tp) end)
      s.put(Duel.SelectCards(tp,hand,0,3),tp)
    end
    if Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsSetCard(SET_DISSONA) end,tp,LOCATION_SIGNI,0,nil):GetCount()<3 then return end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.SendToDeckBottom(tc,false) end
    aux.Discard(1-tp,2)
  end)
  c:RegisterEffect(e1)
end

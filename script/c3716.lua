-- WX25-CP1-002 Get Set,GO！
-- 以下の４つから２つまで選ぶ。《リコレクトアイコン》［４枚以上］代わりに３つまで選ぶ。（最初にすべての選択肢と対象を選ぶ）
-- ①あなたのデッキの上からカードを７枚見る。その中からカードを２枚まで手札に加え、残りをシャッフルしてデッキの一番下に置く。
-- ②あなたの手札から＜ブルアカ＞のシグニ１枚を場に出す。そのシグニの【出】能力は発動しない。
-- ③対戦相手のシグニ１体を対象とし、ターン終了時まで、それは能力を失う。
-- ④対戦相手のシグニ１体を対象とし、それが能力を持たない場合、手札から＜ブルアカ＞のカードを１枚捨ててもよい。そうした場合、それを手札に戻す。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 《リコレクトアイコン》: 루리그 트래시의 아츠 장수. 쓰는 중인 이 아츠는 체크 존이라 세지 않는다(FAQ 1)
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
local function hand_pay(tp,n)
  if Duel.GetMatchingGroup(ba,tp,LOCATION_HAND,0,nil):GetCount()<n or not Duel.SelectYesNo(tp) then return false end
  return Duel.SendToTrash(Duel.SelectDiscard(tp,n,n,ba),REASON_EFFECT+REASON_DISCARD)==n
end
function s.initial_effect(c)
  local modes,targets={},{}
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp)
    modes={}
    for _,m in ipairs(Duel.SelectModes(tp,1,recollect(tp,4) and 3 or 2,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2),aux.Stringid(id,3))) do modes[m+1]=true end
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    targets={}
    if modes[3] then targets[3]=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst() end
    if modes[4] then targets[4]=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst() end
  end)
  -- 위에서부터 차례로. ①로 넣은 카드를 ②로 낼 수 있고(FAQ 2), ③으로 능력을 잃게 한 뒤 ④로 되돌릴 수 있다(FAQ 3)
  e1:SetOperation(function(e,tp)
    if modes[1] then
      local _,rest=aux.ExcavateToHand(tp,7,nil,0,2,true)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(rest,true) end
    end
    if modes[2] then
      local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and ba(x) and Duel.CanPutAll(Group.CreateGroup(x),tp) end,tp,LOCATION_HAND,0,nil)
      local x=Duel.SelectCards(tp,g,1,1):GetFirst()
      if x then Duel.PutOnField(x,tp,true) end
    end
    local t3,t4=targets[3],targets[4]
    if t3 and t3:IsRelateToEffect(e) then
      -- [まで] ターン終了時まで
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetReset(RESET_PHASE+PHASE_END)
      t3:RegisterEffect(e1)
    end
    if t4 and t4:IsRelateToEffect(e) and not t4:HasAbility() and hand_pay(tp,1) and t4:IsRelateToEffect(e) then Duel.SendToHand(t4) end
  end)
  c:RegisterEffect(e1)
end

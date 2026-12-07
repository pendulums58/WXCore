-- WX25-CP1-004 白亜の予告状
-- 以下の４つから２つまで選ぶ。《リコレクトアイコン》［４枚以上］代わりに３つまで選ぶ。（最初にすべての選択肢と対象を選ぶ）
-- ①カードを３枚引く。
-- ②対戦相手のルリグ１体を対象とし、手札から＜ブルアカ＞のカードを１枚捨ててもよい。そうした場合、それをダウンする。
-- ③対戦相手のシグニ１体を対象とし、手札から＜ブルアカ＞のカードを１枚捨ててもよい。そうした場合、それをダウンする。
-- ④対戦相手のシグニ１体を対象とし、手札を４枚捨てる。そうした場合、それをバニッシュする。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 《リコレクトアイコン》: 루리그 트래시의 아츠 장수. 쓰는 중인 이 아츠는 체크 존이라 세지 않는다(FAQ 1)
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
local function lrig(x) return x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end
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
    if modes[2] then targets[2]=Duel.SelectTarget(tp,lrig,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil):GetFirst() end
    if modes[3] then targets[3]=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst() end
    if modes[4] then targets[4]=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst() end
  end)
  e1:SetOperation(function(e,tp)
    if modes[1] then Duel.Draw(tp,3) end
    for i=2,3 do
      local tc=targets[i]
      if tc and tc:IsRelateToEffect(e) and hand_pay(tp,1) and tc:IsRelateToEffect(e) then Duel.Down(tc) end
    end
    -- 패가 3장 이하면 1장도 버릴 수 없고 바니시도 없다(FAQ 2)
    local t4=targets[4]
    if t4 and Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>=4
      and Duel.SendToTrash(Duel.SelectDiscard(tp,4,4),REASON_EFFECT+REASON_DISCARD)==4 and t4:IsRelateToEffect(e) then Duel.Banish(t4) end
  end)
  c:RegisterEffect(e1)
end

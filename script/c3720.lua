-- WX25-CP1-006 諸君、戦列を整えろ
-- 以下の４つから２つまで選ぶ。《リコレクトアイコン》［４枚以上］代わりに３つまで選ぶ。（最初にすべての選択肢と対象を選ぶ）
-- ①【エナチャージ３】
-- ②あなたのエナゾーンから＜ブルアカ＞のシグニ１枚を選び、そのシグニを場に出す。そのシグニの【出】能力は発動しない。
-- ③このターン、次にあなたがルリグによってダメージを受ける場合、代わりにダメージを受けない。
-- ④対戦相手のパワー10000以上のシグニ１体を対象とし、あなたのエナゾーンから＜ブルアカ＞のカード３枚をトラッシュに置いてもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 《リコレクトアイコン》: 루리그 트래시의 아츠 장수. 쓰는 중인 이 아츠는 체크 존이라 세지 않는다(FAQ 1)
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
local function ena_pay(tp,n)
  local g=Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil)
  if g:GetCount()<n or not Duel.SelectYesNo(tp) then return false end
  return Duel.SendToTrash(Duel.SelectCards(tp,g,n,n),REASON_EFFECT)==n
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
    if modes[4] then targets[4]=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=10000 end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst() end
  end)
  e1:SetOperation(function(e,tp)
    if modes[1] then Duel.EnaCharge(tp,3) end
    -- 대상이 아니라 처리할 때 고른다. ①로 놓은 카드도(FAQ 2)
    if modes[2] then
      local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and ba(x) and Duel.CanPutAll(Group.CreateGroup(x),tp) end,tp,LOCATION_ENA,0,nil)
      local x=Duel.SelectCards(tp,g,1,1):GetFirst()
      if x then Duel.PutOnField(x,tp,true) end
    end
    if modes[3] then
      -- [の間] このターン、次に. 【ルリグバリア】와 겹치면 어느 쪽으로 막을지 고른다(FAQ 3)
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_FIELD)
      e1:SetDescription(aux.Stringid(id,2))
      e1:SetCode(EFFECT_NO_DAMAGE)
      e1:SetProperty(EFFECT_FLAG_NEXT_USE)
      e1:SetTargetRange(1,0)
      e1:SetValue(aux.DAMAGE.LRIG)
      e1:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e1,tp)
    end
    local t4=targets[4]
    if t4 and t4:IsRelateToEffect(e) and ena_pay(tp,3) and t4:IsRelateToEffect(e) then Duel.Banish(t4) end
  end)
  c:RegisterEffect(e1)
end

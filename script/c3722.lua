-- WX25-CP1-008 0068 オペラより愛をこめて！
-- 以下の４つから２つまで選ぶ。《リコレクトアイコン》［４枚以上］代わりに３つまで選ぶ。（最初にすべての選択肢と対象を選ぶ）
-- ①あなたのデッキの上からカードを５枚トラッシュに置く。この方法で＜ブルアカ＞のカードがトラッシュに置かれた場合、このターン、次にあなたがダメージを受ける場合、代わりにダメージを受けない。
-- ②あなたのトラッシュからシグニ１枚を選び、そのカードを手札に加える。
-- ③対戦相手のシグニ１体を対象とし、このターン、次にそれがアタックしたとき、ターン終了時まで、それのパワーをあなたのトラッシュにある＜ブルアカ＞のカード１枚につき－2000する。
-- ④対戦相手のシグニ１体を対象とし、このターン終了時、それをバニッシュする。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 《リコレクトアイコン》: 루리그 트래시의 아츠 장수. 쓰는 중인 이 아츠는 체크 존이라 세지 않는다(FAQ 1)
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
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
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- 덱이 4장 이하면 있는 만큼(FAQ 2)
    if modes[1] then
      local g=Duel.GetDecktopGroup(tp,5)
      if g:GetCount()>0 and Duel.SendToTrash(g,REASON_EFFECT)>0 and g:Filter(function(x) return ba(x) and x:IsLocation(LOCATION_TRASH) end,nil):GetCount()>0 then
        -- [の間] このターン、次に
        local e1=Effect.CreateEffect(h)
        e1:SetType(EFFECT_TYPE_FIELD)
        e1:SetDescription(aux.Stringid(id,0))
        e1:SetCode(EFFECT_NO_DAMAGE)
        e1:SetProperty(EFFECT_FLAG_NEXT_USE)
        e1:SetTargetRange(1,0)
        e1:SetReset(RESET_PHASE+PHASE_END)
        Duel.RegisterEffect(e1,tp)
      end
    end
    -- 대상이 아니라 처리할 때 고른다. ①로 트래시에 둔 카드도(FAQ 3)
    if modes[2] then
      local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_TRASH,0,nil),1,1):GetFirst()
      if x then Duel.SendToHand(x) end
    end
    local t3=targets[3]
    if t3 and t3:IsRelateToEffect(e) then
      -- 「次にそれがアタックしたとき」: 트래시의 ＜ブルアカ＞는 그때 센다(FAQ 4)
      local fid,done=t3:GetFieldID(),false
      local g=Effect.CreateEffect(h)
      g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
      g:SetDescription(aux.Stringid(id,2))
      g:SetCode(EVENT_ATTACK)
      g:SetCondition(function(e2,tp2,eg) return not done and eg:GetFirst():GetFieldID()==fid end)
      g:SetOperation(function(e2,tp2,eg)
        done=true
        local x=eg:GetFirst()
        local n=Duel.GetMatchingGroup(ba,tp,LOCATION_TRASH,0,nil):GetCount()
        if n>0 and x:GetFieldID()==fid and x:IsLocation(LOCATION_SIGNI) then aux.AddPower(e,x,-2000*n) end  -- [まで] ターン終了時まで
      end)
      g:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(g,tp)
    end
    local t4=targets[4]
    if t4 and t4:IsRelateToEffect(e) then
      local fid=t4:GetFieldID()
      local g=Effect.CreateEffect(h)
      g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
      g:SetDescription(aux.Stringid(id,3))
      g:SetCode(EVENT_TURN_END)
      g:SetCondition(function() return t4:GetFieldID()==fid and t4:IsLocation(LOCATION_SIGNI) end)
      g:SetOperation(function() if t4:GetFieldID()==fid and t4:IsLocation(LOCATION_SIGNI) then Duel.Banish(t4) end end)
      g:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(g,tp)
    end
  end)
  c:RegisterEffect(e1)
end

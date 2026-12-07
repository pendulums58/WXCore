-- WX25-CP1-001 アリウススクワッド、作戦開始
-- あなたのデッキの上からカードを７枚見る。その中から＜ブルアカ＞のカードを２枚まで公開し手札に加え、残りをシャッフルしてデッキの一番下に置く。その後、この方法でカード２枚を手札に加えた場合、対戦相手のシグニ１体を対象とし、それを手札に戻す。
-- 《リコレクトアイコン》［４枚以上］追加であなたのルリグ１体を対象とし、ターン終了時まで、それは「【自】《ターン１回》：このルリグがアタックしたとき、対戦相手が《無》《無》《無》を支払わないかぎり、対戦相手にダメージを与える。」を得る。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 《リコレクトアイコン》: 루리그 트래시의 아츠 장수. 쓰는 중인 이 아츠는 체크 존이라 세지 않는다(FAQ 1)
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
local function lrig(x) return x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 리코렉트의 대상은 사용할 때, 「その後」의 대상은 손에 넣은 뒤에 고른다(WX25-CP1-007 FAQ 2)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    s.l=recollect(tp,4) and Duel.SelectTarget(tp,lrig,tp,LOCATION_LRIG+LOCATION_ASSIST,0,1,1,nil):GetFirst() or nil
  end)
  e1:SetOperation(function(e,tp)
    local l=s.l
    local sg,rest=aux.ExcavateToHand(tp,7,ba,0,2,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(rest,true) end
    if sg:GetCount()==2 then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
      if tc then Duel.SendToHand(tc) end
    end
    if l and l:IsRelateToEffect(e) then
      -- [まで] ターン終了時まで
      local g=Effect.CreateEffect(e:GetHandler())
      g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g:SetDescription(aux.Stringid(id,0))
      g:SetCode(EVENT_ATTACK)
      g:SetCountLimit(1)
      g:SetOperation(function(e2,tp2)
        if Duel.CanPayEna(1-tp2,"{C}{C}{C}") and Duel.SelectYesNo(1-tp2) and Duel.PayEna(1-tp2,"{C}{C}{C}") then return end
        Duel.Damage(1-tp2)
      end)
      g:SetReset(RESET_PHASE+PHASE_END)
      l:GrantEffect(g)
    end
  end)
  c:RegisterEffect(e1)
end

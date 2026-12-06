-- WXDi-P15-001 リベレーターズフォース
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- カードを３枚引く。あなたの手札から＜解放派＞のシグニを１枚捨ててもよい。そうした場合、対戦相手のライフクロス１枚をクラッシュする。
-- このゲームの間、あなたのセンタールリグは以下の能力を得る。（グロウしても新しいセンタールリグは能力を得たままである）
-- 『【起】エクシード４：あなたのトラッシュから＜解放派＞のシグニを２枚まで対象とし、それらをあなたの＜解放派＞のシグニ２体までの下に置く。』
local s,id=GetID()
-- 트래시의 ＜解放派＞ 시그니를 2장까지 골라 내 ＜解放派＞ 시그니(2체까지)의 아래에. 1체에 2장도, 2체에 1장씩도(FAQ)
function s.under2(e,tp)
  local f=aux.ClassFilter(SYS_KAIHOUHA,0)
  if Duel.GetMatchingGroup(f,tp,LOCATION_SIGNI,0,nil):GetCount()==0 then return end
  local g=Duel.SelectTarget(tp,f,tp,LOCATION_TRASH,0,0,2,nil):Filter(function(x) return x:IsRelateToEffect(e) end,nil)
  for x in g:Iter() do
    local h=Duel.SelectCards(tp,Duel.GetMatchingGroup(f,tp,LOCATION_SIGNI,0,nil),1,1):GetFirst()
    if h and x:IsLocation(LOCATION_TRASH) then Duel.PutUnder(h,x) end
  end
end
function s.initial_effect(c)
  -- 버리지 않아도 「このゲームの間」 이후는 처리한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,3)
    local f=aux.ClassFilter(SYS_KAIHOUHA,0)
    if Duel.GetMatchingGroup(f,tp,LOCATION_HAND,0,nil):GetCount()>0 and Duel.SelectYesNo(tp)
      and Duel.SendToTrash(Duel.SelectDiscard(tp,1,1,f),REASON_EFFECT+REASON_DISCARD)>0 then
      Duel.Crush(1-tp,1)
    end
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_IGNITION)
    g:SetDescription(aux.Stringid(id,0))
    g:SetRange(LOCATION_LRIG)
    g:SetExceedCost(4)
    g:SetOperation(s.under2)
    aux.GameCenterGrant(e,tp,g)
  end)
  c:RegisterEffect(e1)
end
